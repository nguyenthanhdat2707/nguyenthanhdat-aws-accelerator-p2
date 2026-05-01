#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd aws docker
require_env AWS_DEFAULT_REGION AWS_ACCOUNT_ID CI_COMMIT_SHORT_SHA

build_context="${1:?usage: build-and-push.sh <context_dir> <repo_uri> [dockerfile_path]}"
repo_uri="${2:?usage: build-and-push.sh <context_dir> <repo_uri> [dockerfile_path]}"
dockerfile_path="${3:-$build_context/Dockerfile}"

if [[ ! -d "$build_context" ]]; then
  echo "Build context not found: $build_context" >&2
  exit 1
fi

if [[ ! -f "$dockerfile_path" ]]; then
  echo "Dockerfile not found: $dockerfile_path" >&2
  exit 1
fi

ecr_login

sha_image="${repo_uri}:${CI_COMMIT_SHORT_SHA}"
latest_image="${repo_uri}:latest"

docker build -f "$dockerfile_path" -t "$sha_image" "$build_context"
docker push "$sha_image"

if [[ "${CI_COMMIT_BRANCH:-}" == "${CI_DEFAULT_BRANCH:-}" ]]; then
  docker tag "$sha_image" "$latest_image"
  docker push "$latest_image"
fi

echo "Pushed $sha_image"
