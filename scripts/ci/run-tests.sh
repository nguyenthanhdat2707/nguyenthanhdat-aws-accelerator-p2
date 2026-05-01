#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd docker

app_dir="${1:?usage: run-tests.sh <app_dir>}"

if [[ ! -d "$app_dir" ]]; then
  echo "Application directory not found: $app_dir" >&2
  exit 1
fi

if [[ -f "$app_dir/package.json" ]]; then
  if [[ -f "$app_dir/pnpm-lock.yaml" ]]; then
    docker run --rm -v "$PWD/$app_dir:/work" -w /work node:20-alpine \
      sh -lc "corepack enable && pnpm install --frozen-lockfile && pnpm test"
    exit 0
  fi

  if [[ -f "$app_dir/yarn.lock" ]]; then
    docker run --rm -v "$PWD/$app_dir:/work" -w /work node:20-alpine \
      sh -lc "corepack enable && yarn install --frozen-lockfile && yarn test"
    exit 0
  fi

  if [[ -f "$app_dir/package-lock.json" || -f "$app_dir/npm-shrinkwrap.json" ]]; then
    docker run --rm -v "$PWD/$app_dir:/work" -w /work node:20-alpine \
      sh -lc "npm ci && npm test"
    exit 0
  fi

  echo "No npm lockfile found in $app_dir; falling back to npm install for CI tests." >&2
  docker run --rm -v "$PWD/$app_dir:/work" -w /work node:20-alpine \
    sh -lc "npm install && npm test"
  exit 0
fi

if [[ -f "$app_dir/go.mod" ]]; then
  docker run --rm -v "$PWD/$app_dir:/work" -w /work golang:1.24-alpine \
    sh -lc "go test ./..."
  exit 0
fi

if [[ -f "$app_dir/pyproject.toml" || -f "$app_dir/requirements.txt" ]]; then
  docker run --rm -v "$PWD/$app_dir:/work" -w /work python:3.12-alpine \
    sh -lc "pip install --upgrade pip && if [ -f requirements.txt ]; then pip install -r requirements.txt; fi && pip install pytest && pytest"
  exit 0
fi

echo "No supported test manifest found in $app_dir." >&2
exit 1
