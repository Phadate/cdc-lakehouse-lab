#!/usr/bin/env bash
# Idempotent: trades schema, read-only DB role, JDBC Source connector.
# Called from register-connector.sh, so cloud-init and vm-deploy.sh both run it.
set -euo pipefail
cd "$(dirname "$0")/.."            # the docker/ folder
REPO_DIR="$(cd .. && pwd)"

set -a
source .env
set +a

CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"
DB_USER="${POSTGRES_USER:-cdc_admin}"
DB_NAME="${POSTGRES_DB:-sourcedb}"

# Reader password: created once, stored in .env (>> follows the symlink)
if [ -z "${CONNECT_READER_PASSWORD:-}" ]; then
  CONNECT_READER_PASSWORD="$(openssl rand -hex 16)"
  printf '\nCONNECT_READER_PASSWORD=%s\n' "$CONNECT_READER_PASSWORD" >> .env
fi

# 1. Trades table, CCD diary table and trigger
docker exec -i postgres psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  < "$REPO_DIR/lab/postgres/02_trades_schema.sql"

# 2. Read-only role for the connector
docker exec -i postgres psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 \
  -v pw="$CONNECT_READER_PASSWORD" -v db="$DB_NAME" <<'SQL'
SELECT 'CREATE ROLE connect_reader LOGIN'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'connect_reader')\gexec
ALTER ROLE connect_reader PASSWORD :'pw';
GRANT CONNECT ON DATABASE :"db" TO connect_reader;
GRANT USAGE ON SCHEMA public TO connect_reader;
GRANT SELECT ON public.trades_ccd TO connect_reader;
SQL

# 3. JDBC Source connector (PUT creates or updates)
config=$(sed -e "s|__DB_PASSWORD__|$CONNECT_READER_PASSWORD|" -e "s|__DB_NAME__|$DB_NAME|" <<'JSON'
{
  "connector.class": "io.confluent.connect.jdbc.JdbcSourceConnector",
  "tasks.max": "1",
  "connection.url": "jdbc:postgresql://postgres:5432/__DB_NAME__",
  "connection.user": "connect_reader",
  "connection.password": "__DB_PASSWORD__",
  "mode": "incrementing",
  "incrementing.column.name": "commit_seq",
  "table.whitelist": "trades_ccd",
  "topic.prefix": "ccd.",
  "poll.interval.ms": "1000",
  "batch.max.rows": "500",
  "db.timezone": "UTC",
  "key.converter": "org.apache.kafka.connect.json.JsonConverter",
  "key.converter.schemas.enable": "false",
  "value.converter": "org.apache.kafka.connect.json.JsonConverter",
  "value.converter.schemas.enable": "false",
  "value.converter.decimal.format": "NUMERIC",
  "transforms": "createKey,extractKey",
  "transforms.createKey.type": "org.apache.kafka.connect.transforms.ValueToKey",
  "transforms.createKey.fields": "trade_id",
  "transforms.extractKey.type": "org.apache.kafka.connect.transforms.ExtractField$Key",
  "transforms.extractKey.field": "trade_id"
}
JSON
)
curl -fsS -X PUT "$CONNECT_URL/connectors/trades-ccd-source/config" \
  -H "Content-Type: application/json" -d "$config" > /dev/null

# 4. Fail the deploy loudly if the connector does not reach RUNNING
for _ in $(seq 1 30); do
  if curl -fsS "$CONNECT_URL/connectors/trades-ccd-source/status" | python3 -c '
import sys, json
s = json.load(sys.stdin)
ok = s["connector"]["state"] == "RUNNING" and s["tasks"] and all(t["state"] == "RUNNING" for t in s["tasks"])
sys.exit(0 if ok else 1)'; then
    echo "TRADES_PIPELINE_OK: trades-ccd-source connector and task RUNNING"
    exit 0
  fi
  sleep 2
done
echo "trades-ccd-source did not reach RUNNING" >&2
exit 1
