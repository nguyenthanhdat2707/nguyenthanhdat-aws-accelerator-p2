#!/bin/sh
set -eu

template_path="/etc/nginx/templates/default.conf.template"
output_path="/etc/nginx/conf.d/default.conf"

if [ -z "${NGINX_API_UPSTREAM:-}" ]; then
  echo "NGINX_API_UPSTREAM is required" >&2
  exit 1
fi

escaped_upstream=$(printf '%s' "$NGINX_API_UPSTREAM" | sed 's/[&|]/\\&/g')

sed "s|__NGINX_API_UPSTREAM__|$escaped_upstream|g" "$template_path" > "$output_path"
