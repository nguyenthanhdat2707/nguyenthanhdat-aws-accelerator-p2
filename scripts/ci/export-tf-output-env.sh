#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd jq

outputs_file="${TERRAFORM_OUTPUTS_FILE:-${TF_OUTPUTS_FILE:-terraform/envs/dev/terraform-outputs.json}}"

if [[ ! -f "$outputs_file" ]]; then
  echo "Terraform outputs file not found: $outputs_file" >&2
  exit 1
fi

if ! jq -e '.gitlab_ci_variables.value | type == "object"' "$outputs_file" >/dev/null 2>&1; then
  echo "gitlab_ci_variables output is missing from $outputs_file" >&2
  exit 1
fi

echo "Loading CI variables from $outputs_file" >&2

jq -r '
  .gitlab_ci_variables.value
  | to_entries[]
  | select(.value != null)
  | "export \(.key)=\(.value | tostring | @sh)"
' "$outputs_file"
