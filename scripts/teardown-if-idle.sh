#!/usr/bin/env bash
set -euo pipefail

RG="${RG:-rg-cdc-lakehouse-poland}"
STATE_RG="CDC_Lakehouse_Lab"
IDLE_TIMEOUT_MINUTES="${IDLE_TIMEOUT_MINUTES:-${IDLE_MINUTES:-45}}"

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

timestamp_epoch() {
  local timestamp="$1"

  if date -u -d "$timestamp" +%s >/dev/null 2>&1; then
    date -u -d "$timestamp" +%s
  elif date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$timestamp" +%s >/dev/null 2>&1; then
    date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$timestamp" +%s
  elif command -v python3 >/dev/null 2>&1; then
    python3 - "$timestamp" <<'PY'
import datetime
import sys

print(int(datetime.datetime.strptime(sys.argv[1], "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=datetime.timezone.utc).timestamp()))
PY
  else
    echo "Unable to parse timestamp $timestamp on this platform." >&2
    exit 1
  fi
}

last_epoch="$(timestamp_epoch "$last")"
idle=$(( ($(date -u +%s) - last_epoch) / 60 ))
echo "Last active: $last (${idle} min ago, limit ${IDLE_TIMEOUT_MINUTES})"

if (( idle >= IDLE_TIMEOUT_MINUTES )); then
  echo "Idle limit exceeded. Destroying $RG via Terraform..."
  cd "$(dirname "$0")/../infra"
  terraform init -input=false
  terraform destroy -auto-approve -input=false -var "resource_group_name=$RG"
else
  echo "Still active. Nothing to do."
fi
