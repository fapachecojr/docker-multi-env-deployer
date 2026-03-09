#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/deploy.conf"
SYNC_SCRIPT="$SCRIPT_DIR/sync-deploy-conf.sh"

[[ -x "$SYNC_SCRIPT" ]] || { echo "Script de sincronização não encontrado: $SYNC_SCRIPT"; exit 1; }

"$SYNC_SCRIPT" >/dev/null

[[ -f "$CONFIG_FILE" ]] || { echo "Arquivo de configuração não encontrado: $CONFIG_FILE"; exit 1; }

source "$CONFIG_FILE"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"

TIMESTAMP="$(date '+%Y-%m-%d_%H-%M-%S')"
LOG_FILE="$LOG_DIR/deploy_$TIMESTAMP.log"

log() {
  local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  echo "$msg" | tee -a "$LOG_FILE"
}

fail() {
  log "ERRO: $*"
  exit 1
}

exists_env() {
  local env="$1"
  for item in "${ENVIRONMENTS[@]}"; do
    [[ "$item" == "$env" ]] && return 0
  done
  return 1
}

env_dir() { get_env_dir "$1"; }
env_compose_file() { get_compose_file "$1"; }

env_file() {
  local dir
  dir="$(env_dir "$1")"
  [[ -f "$dir/.env" ]] && echo "$dir/.env" || echo ""
}

validate_env() {
  local env="$1"
  local dir compose_file compose_path

  dir="$(env_dir "$env")"
  compose_file="$(env_compose_file "$env")"
  compose_path="$dir/$compose_file"

  [[ -d "$dir" ]] || fail "Diretório não encontrado: $dir"
  [[ -f "$compose_path" ]] || fail "Compose não encontrado: $compose_path"

  docker compose -f "$compose_path" config >/dev/null 2>&1 || fail "Compose inválido"
}

backup_env() {
  local env="$1"
  local file
  file="$(env_file "$env")"

  if [[ -n "$file" ]]; then
    cp "$file" "$BACKUP_DIR/${env}_env_${TIMESTAMP}.bak"
    log "[$env] Backup criado"
  fi
}

run_compose() {
  local env="$1"
  shift

  local dir compose_file
  dir="$(env_dir "$env")"
  compose_file="$(env_compose_file "$env")"

  cd "$dir"
  log "[$env] docker compose -f $compose_file $*"
  docker compose -f "$compose_file" "$@" 2>&1 | tee -a "$LOG_FILE"
}

run_seed() {
  local env="$1"
  local container="${env}-projeto-api-1"
  docker exec -i "$container" sh -c "cd /app && node database/seeders/main.js"
}

stop_app_api_containers() {
  local env="$1"

  for c in "${env}-projeto-app-1" "${env}-projeto-api-1"; do
    docker ps -a --format '{{.Names}}' | grep -qx "$c" && docker stop "$c" || true
  done
}

action_status()   { validate_env "$1"; run_compose "$1" ps; }
action_validate() { validate_env "$1"; }
action_backup()   { validate_env "$1"; backup_env "$1"; }
action_pull()     { validate_env "$1"; run_compose "$1" pull; }
action_build()    { validate_env "$1"; run_compose "$1" build; }
action_up()       { validate_env "$1"; run_compose "$1" up -d; }
action_restart()  { validate_env "$1"; run_compose "$1" restart; }
action_stop()     { validate_env "$1"; run_compose "$1" stop; }
action_down()     { validate_env "$1"; run_compose "$1" down; }
action_logs()     { validate_env "$1"; run_compose "$1" logs --tail=200 -f; }
action_seed()     { run_seed "$1"; }

action_containers() {
  local env="$1"

  if [[ "$env" == "all" ]]; then
    docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
  else
    docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}" | grep "^${env}-" || true
  fi
}

action_ips() {
  local env="$1"

  if [[ "$env" == "all" ]]; then
    docker ps -aq | while read -r cid; do
      docker inspect -f '{{.Name}}|{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "$cid"
    done
  else
    docker ps -aq | while read -r cid; do
      name=$(docker inspect -f '{{.Name}}' "$cid" | sed 's#^/##')
      [[ "$name" == ${env}-* ]] || continue
      docker inspect -f '{{.Name}}|{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "$cid"
    done
  fi | sed 's#^/##' | awk -F'|' '
    BEGIN {
      printf "%-45s %-30s\n","CONTAINER","IPS"
      printf "%-45s %-30s\n","---------","---"
    }
    {
      gsub(/^[ \t]+|[ \t]+$/, "", $2)
      printf "%-45s %-30s\n",$1,$2
    }'
}

action_deploy() {
  validate_env "$1"
  backup_env "$1"
  run_compose "$1" pull || true
  run_compose "$1" up -d --build
}

action_refresh() {
  local env="$1"
  validate_env "$env"
  backup_env "$env"
  stop_app_api_containers "$env"
  run_compose "$env" build --pull
  run_compose "$env" up -d --force-recreate
}

action_prune() {
  docker system prune -f
}

run_action() {
  local env="$1"
  local action="$2"

  case "$action" in
    status) action_status "$env" ;;
    validate) action_validate "$env" ;;
    backup) action_backup "$env" ;;
    pull) action_pull "$env" ;;
    build) action_build "$env" ;;
    deploy) action_deploy "$env" ;;
    refresh) action_refresh "$env" ;;
    up) action_up "$env" ;;
    restart) action_restart "$env" ;;
    stop) action_stop "$env" ;;
    down) action_down "$env" ;;
    containers) action_containers "$env" ;;
    ips) action_ips "$env" ;;
    logs) action_logs "$env" ;;
    seed) action_seed "$env" ;;
    prune) action_prune ;;
    *) exit 1 ;;
  esac
}

main() {
  [[ $# -eq 2 ]] || exit 1

  local target="$1"
  local action="$2"

  if [[ "$target" == "all" ]]; then
    if [[ "$action" == "ips" || "$action" == "containers" ]]; then
      run_action "$target" "$action"
    else
      for env in "${ENVIRONMENTS[@]}"; do
        run_action "$env" "$action"
      done
    fi
  else
    exists_env "$target" || fail "Ambiente inválido: $target"
    run_action "$target" "$action"
  fi
}

main "$@"
