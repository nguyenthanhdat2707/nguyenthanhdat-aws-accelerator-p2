#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

require_cmd curl jq

outputs_file="${TERRAFORM_OUTPUTS_FILE:-${TF_OUTPUTS_FILE:-terraform/envs/dev/terraform-outputs.json}}"
base_url="${APP_BASE_URL:-}"

if [[ -z "$base_url" && -n "${EALB_DNS_NAME:-}" ]]; then
  base_url="http://${EALB_DNS_NAME}"
fi

if [[ -z "$base_url" && -f "$outputs_file" ]]; then
  alb_dns_name="$(jq -r '.ealb_dns_name.value // empty' "$outputs_file")"
  if [[ -n "$alb_dns_name" ]]; then
    base_url="http://${alb_dns_name}"
  fi
fi

if [[ -z "$base_url" ]]; then
  echo "Unable to resolve the deployed application URL." >&2
  echo "Set APP_BASE_URL or EALB_DNS_NAME, or provide $outputs_file from terraform_apply." >&2
  exit 1
fi

base_url="${base_url%/}"
api_url="${base_url}/api/books"
response=""

for _ in $(seq 1 30); do
  if curl -fsS "${base_url}/" >/dev/null 2>&1; then
    if response="$(curl -fsS "$api_url" 2>/dev/null)" && jq -e '.books | arrays' >/dev/null <<<"$response"; then
      break
    fi
  fi

  sleep 10
done

if [[ -z "$response" ]]; then
  echo "Smoke after deploy failed for ${base_url}." >&2
  exit 1
fi

echo "Smoke after deploy passed against ${base_url}"
