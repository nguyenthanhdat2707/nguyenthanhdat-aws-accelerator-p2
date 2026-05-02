#!/usr/bin/env bash
set -euo pipefail

require_cmd() {
  local cmd
  for cmd in "$@"; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
      echo "Missing required command: $cmd" >&2
      exit 1
    fi
  done
}

require_env() {
  local name
  for name in "$@"; do
    if [[ -z "${!name:-}" ]]; then
      echo "Missing required environment variable: $name" >&2
      exit 1
    fi
  done
}

ecr_registry() {
  local registry_ref="${1:-}"
  local account_id

  require_env AWS_DEFAULT_REGION

  if [[ -n "$registry_ref" ]]; then
    printf '%s\n' "${registry_ref%%/*}"
    return 0
  fi

  if [[ -n "${AWS_ACCOUNT_ID:-}" ]]; then
    printf '%s.dkr.ecr.%s.amazonaws.com\n' "$AWS_ACCOUNT_ID" "$AWS_DEFAULT_REGION"
    return 0
  fi

  account_id="$(aws sts get-caller-identity --query Account --output text)"

  if [[ -z "$account_id" || "$account_id" == "None" ]]; then
    echo "Unable to resolve AWS account ID for ECR login." >&2
    exit 1
  fi

  printf '%s.dkr.ecr.%s.amazonaws.com\n' "$account_id" "$AWS_DEFAULT_REGION"
}

ecr_login() {
  require_cmd aws docker
  require_env AWS_DEFAULT_REGION
  aws ecr get-login-password --region "$AWS_DEFAULT_REGION" | docker login --username AWS --password-stdin "$(ecr_registry "${1:-}")"
}

task_definition_json() {
  local task_definition="$1"
  aws ecs describe-task-definition \
    --task-definition "$task_definition" \
    --query taskDefinition \
    --output json
}

register_task_definition_with_image() {
  local task_definition="$1"
  local container_name="$2"
  local image_uri="$3"
  local current_json
  local register_json

  current_json="$(task_definition_json "$task_definition")"

  if ! jq -e --arg cname "$container_name" '.containerDefinitions[] | select(.name == $cname)' >/dev/null <<<"$current_json"; then
    echo "Container '$container_name' was not found in task definition '$task_definition'." >&2
    exit 1
  fi

  register_json="$(jq \
    --arg cname "$container_name" \
    --arg image "$image_uri" \
    '
      del(
        .taskDefinitionArn,
        .revision,
        .status,
        .requiresAttributes,
        .compatibilities,
        .registeredAt,
        .registeredBy,
        .deregisteredAt
      )
      | .containerDefinitions = (
          .containerDefinitions
          | map(if .name == $cname then .image = $image else . end)
        )
    ' <<<"$current_json")"

  aws ecs register-task-definition \
    --cli-input-json "$register_json" \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text
}

csv_to_json_array() {
  local csv="$1"
  jq -cn --arg csv "$csv" '
    $csv
    | split(",")
    | map(gsub("^\\s+|\\s+$"; ""))
    | map(select(length > 0))
  '
}

task_arn_to_id() {
  local task_arn="$1"
  printf '%s\n' "${task_arn##*/}"
}

get_log_group_for_container() {
  local task_definition="$1"
  local container_name="$2"
  task_definition_json "$task_definition" | jq -r --arg cname "$container_name" '
    .containerDefinitions[]
    | select(.name == $cname)
    | .logConfiguration.options["awslogs-group"] // empty
  '
}

get_log_stream_prefix_for_container() {
  local task_definition="$1"
  local container_name="$2"
  task_definition_json "$task_definition" | jq -r --arg cname "$container_name" '
    .containerDefinitions[]
    | select(.name == $cname)
    | .logConfiguration.options["awslogs-stream-prefix"] // empty
  '
}

print_recent_logs() {
  local log_group="$1"
  local stream_prefix="$2"
  local container_name="$3"
  local task_arn="$4"
  local task_id
  local stream_name

  task_id="$(task_arn_to_id "$task_arn")"
  stream_name="$(
    aws logs describe-log-streams \
      --log-group-name "$log_group" \
      --log-stream-name-prefix "${stream_prefix}/${container_name}/${task_id}" \
      --max-items 1 \
      --query 'logStreams[0].logStreamName' \
      --output text 2>/dev/null || true
  )"

  if [[ -z "$stream_name" || "$stream_name" == "None" ]]; then
    echo "No CloudWatch log stream found for task $task_id." >&2
    return 0
  fi

  echo "CloudWatch logs from $stream_name:"
  aws logs get-log-events \
    --log-group-name "$log_group" \
    --log-stream-name "$stream_name" \
    --query 'events[].message' \
    --output text || true
}
