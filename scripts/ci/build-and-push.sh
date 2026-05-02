#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd aws docker
require_env AWS_DEFAULT_REGION CI_COMMIT_SHORT_SHA

build_context="${1:?usage: build-and-push.sh <context_dir> <repo_uri> [dockerfile_path] [image_tag] [latest_tag]}"
repo_uri="${2:?usage: build-and-push.sh <context_dir> <repo_uri> [dockerfile_path] [image_tag] [latest_tag]}"
dockerfile_path="${3:-$build_context/Dockerfile}"
image_tag="${4:-$CI_COMMIT_SHORT_SHA}"
latest_tag="${5:-latest}"

if [[ ! -d "$build_context" ]]; then
  echo "Build context not found: $build_context" >&2
  exit 1
fi

if [[ ! -f "$dockerfile_path" ]]; then
  echo "Dockerfile not found: $dockerfile_path" >&2
  exit 1
fi

ecr_login "$repo_uri"

tagged_image="${repo_uri}:${image_tag}"

docker build -f "$dockerfile_path" -t "$tagged_image" "$build_context"
docker push "$tagged_image"

if [[ "${CI_COMMIT_BRANCH:-}" == "${CI_DEFAULT_BRANCH:-}" && -n "$latest_tag" ]]; then
  latest_image="${repo_uri}:${latest_tag}"
  docker tag "$tagged_image" "$latest_image"
  docker push "$latest_image"
fi

echo "Pushed $tagged_image"
