#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_SCRIPT="$SCRIPT_DIR/deploy.sh"
SYNC_SCRIPT="$SCRIPT_DIR/sync-deploy-conf.sh"
CONFIG_FILE="$SCRIPT_DIR/deploy.conf"

[[ -x "$DEPLOY_SCRIPT" ]] || { echo "Script de deploy não encontrado: $DEPLOY_SCRIPT"; exit 1; }
[[ -x "$SYNC_SCRIPT" ]] || { echo "Script de sincronização não encontrado: $SYNC_SCRIPT"; exit 1; }

"$SYNC_SCRIPT" >/dev/null

[[ -f "$CONFIG_FILE" ]] || { echo "Arquivo de configuração não encontrado: $CONFIG_FILE"; exit 1; }

source "$CONFIG_FILE"

[[ ${#ENVIRONMENTS[@]} -gt 0 ]] || { echo "Nenhum ambiente encontrado."; exit 1; }

ENV_OPTIONS=()
for env in "${ENVIRONMENTS[@]}"; do
  ENV_OPTIONS+=("$env" "$env")
done
ENV_OPTIONS+=("all" "Todos os ambientes")

ENV=$(
  whiptail \
    --title "Ambiente de Deploy" \
    --menu "Escolha o ambiente" 28 90 20 \
    "${ENV_OPTIONS[@]}" \
    3>&1 1>&2 2>&3
)

if [[ $? -ne 0 ]]; then
  clear
  exit 0
fi

ACTION=$(
  whiptail \
    --title "Ação" \
    --menu "Escolha a ação" 24 72 16 \
    "status" "Status containers" \
    "deploy" "Deploy completo" \
    "refresh" "Stop + Build --pull + Force recreate" \
    "build" "Build containers" \
    "up" "Subir containers" \
    "restart" "Reiniciar containers" \
    "stop" "Parar containers" \
    "down" "Derrubar ambiente" \
    "containers" "Listar containers do ambiente" \
    "ips" "Listar IPs" \
    "logs" "Ver logs" \
    "validate" "Validar ambiente" \
    "backup" "Backup do .env" \
    "pull" "Baixar imagens" \
    "seed" "Rodar seeders" \
    "prune" "Limpeza Docker" \
    3>&1 1>&2 2>&3
)

if [[ $? -ne 0 ]]; then
  clear
  exit 0
fi

clear
echo "Executando: $ENV -> $ACTION"
echo

"$DEPLOY_SCRIPT" "$ENV" "$ACTION"
