#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd aws jq
require_env ECS_CLUSTER_NAME

service_name="${1:?usage: deploy-service.sh <service_name> <container_name> <image_uri>}"
container_name="${2:?usage: deploy-service.sh <service_name> <container_name> <image_uri>}"
image_uri="${3:?usage: deploy-service.sh <service_name> <container_name> <image_uri>}"

current_task_definition="$(
  aws ecs describe-services \
    --cluster "$ECS_CLUSTER_NAME" \
    --services "$service_name" \
    --query 'services[0].taskDefinition' \
    --output text
)"

if [[ -z "$current_task_definition" || "$current_task_definition" == "None" ]]; then
  echo "Could not resolve the current task definition for service $service_name." >&2
  exit 1
fi

new_task_definition="$(register_task_definition_with_image "$current_task_definition" "$container_name" "$image_uri")"

aws ecs update-service \
  --cluster "$ECS_CLUSTER_NAME" \
  --service "$service_name" \
  --task-definition "$new_task_definition" \
  --force-new-deployment >/dev/null

aws ecs wait services-stable --cluster "$ECS_CLUSTER_NAME" --services "$service_name"

echo "Service $service_name is stable on task definition $new_task_definition."
