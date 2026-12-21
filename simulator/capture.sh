#!/usr/bin/env bash
# P0-01: play one charger visit against log_server.rb and save the raw messages.
# Run from the repository root: bash simulator/capture.sh
set -euo pipefail
export MSYS_NO_PATHCONV=1

SIM=ghcr.io/shiv3/ocpp-cp-simulator@sha256:c389cb56a4ab570fd90c6f2ce8921f0023cace0484d514c089e977ad23e0b290
NET=chargeops-p0
OUT=simulator/samples
HERE="$(pwd -W 2>/dev/null || pwd)/simulator"
# A fresh test key on every run; it is never written to disk.
KEY="$(od -An -N20 -tx1 /dev/urandom | tr -d ' \n')"

cleanup() {
  docker rm -f csms >/dev/null 2>&1 || true
  docker network rm "$NET" >/dev/null 2>&1 || true
}
trap cleanup EXIT
cleanup

mkdir -p "$OUT"
docker network create "$NET" >/dev/null
docker run -d --name csms --network "$NET" -e CHARGER_KEY="$KEY" \
  -v "$HERE:/sim:ro" ruby:4.0-slim ruby /sim/log_server.rb >/dev/null
sleep 3

send() { printf '%s\n' "$1"; sleep "${2:-1}"; }
now() { date -u +%Y-%m-%dT%H:%M:%SZ; }

{
  send '{"id":1,"command":"connect"}' 4
  send '{"id":2,"command":"heartbeat"}'
  send '{"id":3,"command":"update_connector_status","params":{"connector":1,"status":"Preparing"}}'
  send '{"id":4,"command":"authorize","params":{"tagId":"RFID-123"}}'
  send '{"id":5,"command":"set_meter_value","params":{"connector":1,"value":10000}}'
  send '{"id":6,"command":"start_transaction","params":{"connector":1,"tagId":"RFID-123"}}' 3
  send '{"id":7,"command":"set_meter_value","params":{"connector":1,"value":10160}}'
  send '{"id":8,"command":"send_meter_value","params":{"connector":1}}' 2
  send '{"id":9,"command":"set_meter_value","params":{"connector":1,"value":22500}}'
  send '{"id":10,"command":"stop_transaction","params":{"connector":1}}' 3
  send '{"id":11,"command":"update_connector_status","params":{"connector":1,"status":"Faulted","errorCode":"GroundFailure"}}' 2
} | docker run -i --rm --network "$NET" "$SIM" --json --log-to-stderr \
      --cp-id KR-12 --ws-url ws://csms:9000/ocpp/ \
      --security-profile 1 --authorization-key "$KEY" \
      >/dev/null 2>&1 || true

docker logs csms >"$OUT/one-visit.jsonl" 2>&1
