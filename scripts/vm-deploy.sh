#!/usr/bin/env bash
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/cdc-lakehouse-lab}"
DOCKER_DIR="$APP_DIR/docker"
DEPLOY_REF="${1:-}"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run this script as root through Azure VM Run Command." >&2
  exit 1
fi

if [[ -z "$DEPLOY_REF" ]]; then
  echo "Usage: vm-deploy.sh <git-commit-or-ref>" >&2
  exit 2
fi

cloud-init status --wait

if [[ ! -d "$APP_DIR/.git" ]]; then
  echo "Repository not found at $APP_DIR; cloud-init may still be initializing." >&2
  exit 1
fi

if [[ ! -f /opt/cdc-lab/.env ]]; then
  echo "Environment file /opt/cdc-lab/.env is missing." >&2
  exit 1
fi

git -C "$APP_DIR" fetch --quiet --depth 1 origin "$DEPLOY_REF"
git -C "$APP_DIR" checkout --quiet --detach FETCH_HEAD

if [[ ! -f "$DOCKER_DIR/docker-compose.yml" ]]; then
  echo "Docker Compose configuration not found at $DOCKER_DIR." >&2
  exit 1
fi

ln -sfn /opt/cdc-lab/.env "$DOCKER_DIR/.env"
cd "$DOCKER_DIR"
docker compose config --quiet
docker compose pull
docker compose up -d --wait --remove-orphans

for ((attempt = 1; attempt <= 60; attempt++)); do
  if curl --fail --silent http://localhost:8083/ >/dev/null; then
    break
  fi
  if (( attempt == 60 )); then
    echo "Kafka Connect did not become ready within 5 minutes." >&2
    exit 1
  fi
  sleep 5
done

bash "$DOCKER_DIR/scripts/register-connector.sh"
echo "DEPLOY_OK ref=$(git -C "$APP_DIR" rev-parse --short HEAD)"
