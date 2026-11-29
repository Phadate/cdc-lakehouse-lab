#!/usr/bin/env bash
set -euo pipefail

RG="${RG:-rg-cdc-lakehouse-poland}"
STATE_RG="CDC_Lakehouse_Lab"
IDLE_MINUTES="${IDLE_MINUTES:-20}"

# Safety guard: never operate on the state RG
if [[ "${RG,,}" == "${STATE_RG,,}" ]]; then
  echo "Refusing to run against the state resource group." >&2
  exit 1
fi

if [[ "$(az group exists -n "$RG")" != "true" ]]; then
  echo "$RG does not exist (nothing deployed or already torn down). Exiting."
  exit 0
fi

last=$(az group show -n "$RG" --query 'tags."last-active"' -o tsv || true)

if [[ -z "$last" || "$last" == "None" ]]; then
  echo "$RG exists but has no last-active tag. Skipping; check manually." >&2
  exit 0
fi

idle=$(( ( $(date -u +%s) - $(date -u -d "$last" +%s) ) / 60 ))
echo "Last active: $last (${idle} min ago, limit ${IDLE_MINUTES})"

if (( idle >= IDLE_MINUTES )); then
  echo "Idle limit exceeded. Destroying $RG via Terraform..."
  cd "$(dirname "$0")/../infra"
  terraform init -input=false
  terraform destroy -auto-approve -input=false -var "resource_group_name=$RG"
else
  echo "Still active. Nothing to do."
fi
