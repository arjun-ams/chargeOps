#!/usr/bin/env bash
# Make the running simulator (KR-12) report a fault, or clear it. From Git Bash:
#   bash simulator/fault.sh
#   bash simulator/fault.sh clear
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1

status="Faulted"
[ "${1:-}" = "clear" ] && status="Available"

docker compose exec -T -e NODE_NO_WARNINGS=1 simulator sh -c \
  'bun dist-cli/main.js --cp-id "$CHARGER_ID" --http-url "http://127.0.0.1:$HTTP_PORT" --send "$1"' _ \
  "{\"command\":\"update_connector_status\",\"params\":{\"connector\":1,\"status\":\"$status\"}}"
echo
echo "Plug 1 now reports: $status"
