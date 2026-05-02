#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd docker curl jq

PROJECT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.yml"

export VITE_API_URL="${VITE_API_URL:-/api}"
export NGINX_API_UPSTREAM="${NGINX_API_UPSTREAM:-http://backend:8080}"
export FRONTEND_HOST_PORT="${FRONTEND_HOST_PORT:-9090}"

MYSQL_CONTAINER="repo_testecs_mysql"
BACKEND_CONTAINER="repo_testecs_backend"
FRONTEND_CONTAINER="repo_testecs_frontend"

detect_smoke_base_url() {
  if [[ -n "${SMOKE_BASE_URL:-}" ]]; then
    echo "$SMOKE_BASE_URL"
    return
  fi

  # Khi chạy trong GitLab Docker executor:
  # 127.0.0.1 là CI job container, không phải Docker host.
  # Cần gọi qua default gateway để tới port publish của Docker host.
  if [[ -f /.dockerenv ]]; then
    if ! command -v ip >/dev/null 2>&1; then
      echo "Command 'ip' not found. Install iproute2 in CI." >&2
      exit 1
    fi

    local gateway
    gateway="$(ip route | awk '/default/ {print $3; exit}')"

    if [[ -z "$gateway" ]]; then
      echo "Cannot detect Docker host gateway from CI container." >&2
      exit 1
    fi

    echo "http://${gateway}:${FRONTEND_HOST_PORT}"
    return
  fi

  # Khi chạy trực tiếp trên máy local/runner host.
  echo "http://127.0.0.1:${FRONTEND_HOST_PORT}"
}

cleanup() {
  docker compose -f "$COMPOSE_FILE" down -v --remove-orphans >/dev/null 2>&1 || true
  docker rm -f "$FRONTEND_CONTAINER" "$BACKEND_CONTAINER" "$MYSQL_CONTAINER" >/dev/null 2>&1 || true
}

debug_on_fail() {
  echo
  echo "================ DEBUG: networking ================"
  echo "SMOKE_BASE_URL=${SMOKE_BASE_URL:-}"
  echo "Detected base URL=${BASE_URL:-}"
  hostname -i || true
  ip route || true
  docker port "$FRONTEND_CONTAINER" || true

  echo
  echo "================ DEBUG: docker compose ps ================"
  docker compose -f "$COMPOSE_FILE" ps || true

  echo
  echo "================ DEBUG: docker compose logs ================"
  docker compose -f "$COMPOSE_FILE" logs --no-color --tail=200 || true

  echo
  echo "================ DEBUG: mysql health ================"
  docker inspect "$MYSQL_CONTAINER" --format '{{json .State.Health}}' 2>/dev/null | jq . || true

  echo
  echo "================ DEBUG: mysql logs ================"
  docker logs "$MYSQL_CONTAINER" || true

  echo
  echo "================ DEBUG: backend logs ================"
  docker logs "$BACKEND_CONTAINER" || true

  echo
  echo "================ DEBUG: frontend logs ================"
  docker logs "$FRONTEND_CONTAINER" || true
}

on_exit() {
  rc=$?

  if [[ "$rc" -ne 0 ]]; then
    debug_on_fail
  fi

  cleanup
  exit "$rc"
}

trap on_exit EXIT

if ! docker compose version >/dev/null 2>&1; then
  echo "docker compose plugin not found. Install docker-cli-compose in CI." >&2
  exit 1
fi

if [[ ! -f "$COMPOSE_FILE" ]]; then
  echo "docker-compose.yml not found: $COMPOSE_FILE" >&2
  exit 1
fi

if [[ ! -f "$PROJECT_DIR/backend/db.sql" ]]; then
  echo "DB init file not found: $PROJECT_DIR/backend/db.sql" >&2
  exit 1
fi

BASE_URL="$(detect_smoke_base_url)"

echo "Using compose file: $COMPOSE_FILE"
echo "Using VITE_API_URL=$VITE_API_URL"
echo "Using NGINX_API_UPSTREAM=$NGINX_API_UPSTREAM"
echo "Using FRONTEND_HOST_PORT=$FRONTEND_HOST_PORT"
echo "Using BASE_URL=$BASE_URL"

echo "Checking DB init file..."
ls -la "$PROJECT_DIR/backend/db.sql"

cleanup

docker compose -f "$COMPOSE_FILE" up -d --build

response=""
ready="false"

for i in $(seq 1 60); do
  if response="$(curl -fsS "$BASE_URL/api/books" 2>/dev/null)"; then
    if jq -e '.books | length > 0' >/dev/null <<<"$response"; then
      ready="true"
      break
    fi
  fi

  echo "Waiting for app to be ready... attempt=$i/60"
  sleep 2
done

if [[ "$ready" != "true" ]]; then
  echo "Smoke test failed: frontend proxy did not return valid book data." >&2
  echo "Last response:" >&2
  echo "${response:-<empty>}" >&2
  exit 1
fi

jq -e 'any(.books[]; .title == "Pride and Prejudice")' >/dev/null <<<"$response"

curl -fsS "$BASE_URL" >/dev/null

echo "Smoke test passed with BASE_URL=$BASE_URL and NGINX_API_UPSTREAM=$NGINX_API_UPSTREAM"
