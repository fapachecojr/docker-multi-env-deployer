#!/usr/bin/env bash

set -Eeuo pipefail

BASE_DIR="/home/root/deployments"
CONFIG_FILE="/home/root/script-sh/deploy.conf"
LOG_DIR="/home/root/script-sh/logs"
BACKUP_DIR="/home/root/script-sh/backups"

TMP_FILE="$(mktemp)"

map_env_name() {
  local full_path="$1"
  local rel="${full_path#${BASE_DIR}/}"
  echo "$rel" | sed 's#/#-#g'
}

{
  echo "LOG_DIR=\"$LOG_DIR\""
  echo "BACKUP_DIR=\"$BACKUP_DIR\""
  echo
  echo "ENVIRONMENTS=("

  find "$BASE_DIR" -type f \( -name 'docker-compose.yml' -o -name 'docker-compose.production.yml' \) \
    | sort \
    | while read -r compose_file; do
        env_dir="$(dirname "$compose_file")"
        env_name="$(map_env_name "$env_dir")"
        echo "  \"$env_name\""
      done

  echo ")"
  echo
  echo "get_env_dir() {"
  echo "  case \"\$1\" in"

  find "$BASE_DIR" -type f \( -name 'docker-compose.yml' -o -name 'docker-compose.production.yml' \) \
    | sort \
    | while read -r compose_file; do
        env_dir="$(dirname "$compose_file")"
        env_name="$(map_env_name "$env_dir")"
        echo "    $env_name) echo \"$env_dir\" ;;"
      done

  echo "    *) return 1 ;;"
  echo "  esac"
  echo "}"
  echo
  echo "get_compose_file() {"
  echo "  case \"\$1\" in"

  find "$BASE_DIR" -type f \( -name 'docker-compose.yml' -o -name 'docker-compose.production.yml' \) \
    | sort \
    | while read -r compose_file; do
        env_dir="$(dirname "$compose_file")"
        env_name="$(map_env_name "$env_dir")"
        compose_name="$(basename "$compose_file")"
        echo "    $env_name) echo \"$compose_name\" ;;"
      done

  echo "    *) return 1 ;;"
  echo "  esac"
  echo "}"
} > "$TMP_FILE"

mv "$TMP_FILE" "$CONFIG_FILE"

echo "deploy.conf atualizado em: $CONFIG_FILE"
