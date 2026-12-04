#!/usr/bin/env bash
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/cdc-lakehouse-lab}"
DOCKER_DIR="$APP_DIR/docker"
REPO_URL="${REPO_URL:-https://github.com/Phadate/cdc-lakehouse-lab.git}"
DEPLOY_SHA="${1:-${DEPLOY_SHA:-}}"
ENV_FILE="${ENV_FILE:-/opt/cdc-lab/.env}"

export HOME="${HOME:-/root}"
git config --global --add safe.directory "$APP_DIR"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run this script as root through Azure VM Run Command." >&2
  exit 1
fi

if [[ -z "$DEPLOY_SHA" ]]; then
  echo "Usage: vm-deploy.sh <commit-sha>" >&2
  exit 2
fi

if [[ ! "$DEPLOY_SHA" =~ ^[[:xdigit:]]{40}$ ]]; then
  echo "Deployment reference must be a full 40-character commit SHA." >&2
  exit 2
fi

if command -v cloud-init >/dev/null 2>&1 && ! cloud-init status --wait; then
  echo "cloud-init reported an error; checking whether Docker is usable." >&2
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is not installed; VM provisioning has not completed." >&2
  exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Environment file $ENV_FILE is missing." >&2
  exit 1
fi

if [[ ! -d "$APP_DIR/.git" ]]; then
  if [[ -e "$APP_DIR" ]] && [[ -n "$(find "$APP_DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    echo "$APP_DIR exists but is not a Git checkout; refusing to overwrite it." >&2
    exit 1
  fi
  mkdir -p "$(dirname "$APP_DIR")"
  git clone --quiet --no-checkout --depth 1 "$REPO_URL" "$APP_DIR"
fi

if git -C "$APP_DIR" remote get-url origin >/dev/null 2>&1; then
  git -C "$APP_DIR" remote set-url origin "$REPO_URL"
else
  git -C "$APP_DIR" remote add origin "$REPO_URL"
fi

git -C "$APP_DIR" fetch --quiet --depth 1 origin "$DEPLOY_SHA"
git -C "$APP_DIR" checkout --quiet --force --detach FETCH_HEAD

if [[ ! -f "$DOCKER_DIR/docker-compose.yml" ]]; then
  echo "Docker Compose configuration not found at $DOCKER_DIR." >&2
  exit 1
fi

ln -sfn "$ENV_FILE" "$DOCKER_DIR/.env"
cd "$DOCKER_DIR"
docker compose config --quiet
docker compose pull --ignore-buildable
docker compose build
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
echo "DEPLOY_OK sha=$(git -C "$APP_DIR" rev-parse HEAD)"
