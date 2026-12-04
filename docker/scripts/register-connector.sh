#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

set -a
source .env
set +a

CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"

config=$(cat <<EOF
{
  "connector.class": "io.debezium.connector.postgresql.PostgresConnector",
  "plugin.name": "pgoutput",
  "database.hostname": "postgres",
  "database.port": "5432",
  "database.user": "${POSTGRES_USER:-cdc_admin}",
  "database.password": "${POSTGRES_PASSWORD}",
  "database.dbname": "${POSTGRES_DB:-sourcedb}",
  "topic.prefix": "cdc",
  "table.include.list": "public.customers",
  "slot.name": "debezium_slot",
  "publication.autocreate.mode": "filtered"
}
EOF
)

if curl -fsS "$CONNECT_URL/connectors/postgres-cdc" >/dev/null; then
  curl -fsS -X PUT "$CONNECT_URL/connectors/postgres-cdc/config" \
    -H "Content-Type: application/json" \
    -d "$config"
else
  curl -fsS -X POST "$CONNECT_URL/connectors" \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"postgres-cdc\",\"config\":$config}"
fi
echo

bash scripts/bootstrap-trades.sh
