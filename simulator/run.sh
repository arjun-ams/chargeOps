#!/usr/bin/env bash
# Start one simulated charger with its own password. From Git Bash:
#   bash simulator/run.sh          (KR-12)
#   bash simulator/run.sh KR-13
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1

charger="${1:-KR-12}"
charger="${charger^^}"

# A random secret for this computer only. .env is never committed.
if ! grep -qs '^SIM_SECRET=.' .env; then
  echo "SIM_SECRET=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')" >> .env
  echo "Created a local simulator secret in .env"
fi

docker compose up -d --wait web
docker compose run --rm -T web bin/rails "simulator:set_password[$charger]"
SIM_CHARGER="$charger" docker compose up -d --force-recreate simulator

echo "Simulator running as $charger. Watch it: docker compose logs -f gateway simulator"
