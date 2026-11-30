#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

set -a
source .env
set +a

CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"

curl -fsS -X POST "$CONNECT_URL/connectors" \
  -H "Content-Type: application/json" \
  -d @- <<EOF
{
  "name": "postgres-cdc",
  "config": {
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
}
EOF
echo
