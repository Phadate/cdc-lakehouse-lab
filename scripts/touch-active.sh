#!/usr/bin/env bash
set -euo pipefail
RG="${RG:-rg-cdc-lakehouse-poland}"

az tag update \
  --resource-id "/subscriptions/$(az account show --query id -o tsv)/resourceGroups/$RG" \
  --operation merge \
  --tags last-active="$(date -u +%Y-%m-%dT%H:%M:%SZ)"





