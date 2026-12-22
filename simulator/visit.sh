#!/usr/bin/env bash
# Play one charge on the running simulator. From Git Bash, after simulator/run.sh:
#   bash simulator/visit.sh            (card RFID-123)
#   bash simulator/visit.sh RFID-124
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1

card="${1:-RFID-123}"
charger="$(docker compose exec -T simulator printenv CHARGER_ID | tr -d '\r')"

send() {
  docker compose exec -T -e NODE_NO_WARNINGS=1 simulator sh -c \
    'bun dist-cli/main.js --cp-id "$CHARGER_ID" --http-url "http://127.0.0.1:$HTTP_PORT" --send "$1"' _ "$1"
  echo
  sleep "${2:-2}"
}

echo "Playing one charge on $charger with card $card"
send '{"command":"update_connector_status","params":{"connector":1,"status":"Preparing"}}'
send "{\"command\":\"authorize\",\"params\":{\"tagId\":\"$card\"}}"
send '{"command":"set_meter_value","params":{"connector":1,"value":10000}}' 1
send "{\"command\":\"start_transaction\",\"params\":{\"connector\":1,\"tagId\":\"$card\"}}" 4
for reading in 12000 14500 17000; do
  send "{\"command\":\"set_meter_value\",\"params\":{\"connector\":1,\"value\":$reading}}" 1
  send '{"command":"send_meter_value","params":{"connector":1}}' 3
done
send '{"command":"stop_transaction","params":{"connector":1}}' 3
send '{"command":"update_connector_status","params":{"connector":1,"status":"Available"}}'
echo "Done."
