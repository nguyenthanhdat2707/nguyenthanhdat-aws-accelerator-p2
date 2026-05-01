#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd aws jq
require_env ECS_CLUSTER_NAME MIGRATION_TASK_DEFINITION_FAMILY PRIVATE_APP_SUBNET_IDS MIGRATION_SG_ID

container_name="${MIGRATION_CONTAINER_NAME:-migration}"
task_definition_ref="$MIGRATION_TASK_DEFINITION_FAMILY"

if [[ -n "${MIGRATION_IMAGE:-}" ]]; then
  task_definition_ref="$(register_task_definition_with_image "$MIGRATION_TASK_DEFINITION_FAMILY" "$container_name" "$MIGRATION_IMAGE")"
fi

subnets_json="$(csv_to_json_array "$PRIVATE_APP_SUBNET_IDS")"
network_config="$(
  jq -cn \
    --argjson subnets "$subnets_json" \
    --arg sg "$MIGRATION_SG_ID" \
    '{awsvpcConfiguration:{subnets:$subnets,securityGroups:[$sg],assignPublicIp:"DISABLED"}}'
)"

run_output="$(
  aws ecs run-task \
    --cluster "$ECS_CLUSTER_NAME" \
    --launch-type FARGATE \
    --task-definition "$task_definition_ref" \
    --network-configuration "$network_config" \
    --output json
)"

if [[ "$(jq '.failures | length' <<<"$run_output")" != "0" ]]; then
  echo "ECS reported failures while starting the migration task:" >&2
  jq -r '.failures[] | "\(.arn // "n/a"): \(.reason) \(.detail // "")"' <<<"$run_output" >&2
  exit 1
fi

task_arn="$(jq -r '.tasks[0].taskArn // empty' <<<"$run_output")"

if [[ -z "$task_arn" ]]; then
  echo "Migration task was not started." >&2
  exit 1
fi

aws ecs wait tasks-stopped --cluster "$ECS_CLUSTER_NAME" --tasks "$task_arn"

task_result="$(aws ecs describe-tasks --cluster "$ECS_CLUSTER_NAME" --tasks "$task_arn" --output json)"
exit_code="$(
  jq -r --arg cname "$container_name" '
    .tasks[0].containers[]
    | select(.name == $cname)
    | (.exitCode // empty)
  ' <<<"$task_result" | head -n1
)"
stopped_reason="$(jq -r '.tasks[0].stoppedReason // ""' <<<"$task_result")"
container_reason="$(
  jq -r --arg cname "$container_name" '
    .tasks[0].containers[]
    | select(.name == $cname)
    | (.reason // "")
  ' <<<"$task_result" | head -n1
)"

log_group="$(get_log_group_for_container "$task_definition_ref" "$container_name")"
stream_prefix="$(get_log_stream_prefix_for_container "$task_definition_ref" "$container_name")"

if [[ -n "$log_group" && -n "$stream_prefix" ]]; then
  print_recent_logs "$log_group" "$stream_prefix" "$container_name" "$task_arn"
fi

if [[ "$exit_code" != "0" ]]; then
  echo "Migration failed with exit code '${exit_code:-unknown}'." >&2
  if [[ -n "$stopped_reason" ]]; then
    echo "Stopped reason: $stopped_reason" >&2
  fi
  if [[ -n "$container_reason" ]]; then
    echo "Container reason: $container_reason" >&2
  fi
  exit 1
fi

echo "Migration completed successfully."
