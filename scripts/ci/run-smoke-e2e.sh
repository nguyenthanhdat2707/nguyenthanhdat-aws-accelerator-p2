#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd docker curl jq

PROJECT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
COMPOSE_FILE="$PROJECT_DIR/docker-compose.yml"

export VITE_API_URL="${VITE_API_URL:-/api}"
export NGINX_API_UPSTREAM="${NGINX_API_UPSTREAM:-http://backend:3200}"

cleanup() {
  docker compose -f "$COMPOSE_FILE" down -v --remove-orphans >/dev/null 2>&1 || true
  docker rm -f repo_testecs_frontend repo_testecs_backend repo_testecs_mysql >/dev/null 2>&1 || true
}

trap cleanup EXIT

cleanup

docker compose -f "$COMPOSE_FILE" up -d --build

response=""
for _ in $(seq 1 60); do
  if response="$(curl -fsS http://127.0.0.1:8080/api/books 2>/dev/null)"; then
    if jq -e '.books | length > 0' >/dev/null <<<"$response"; then
      break
    fi
  fi

  sleep 2
done

if [[ -z "$response" ]]; then
  echo "Smoke test failed: frontend proxy did not return any book data." >&2
  exit 1
fi

jq -e 'any(.books[]; .title == "Pride and Prejudice")' >/dev/null <<<"$response"
curl -fsS http://127.0.0.1:8080 >/dev/null

echo "Smoke test passed with NGINX_API_UPSTREAM=$NGINX_API_UPSTREAM"
