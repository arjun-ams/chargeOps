#!/usr/bin/env bash
# Start the whole sample network: KR-12 on the simulator, the others in the fleet. From Git Bash:
#   bash simulator/fleet.sh
# Stop the fleet: docker compose stop fleet
set -euo pipefail
cd "$(dirname "$0")/.."
source simulator/prepare.sh

FLEET="$FLEET" docker compose --profile fleet up -d --force-recreate fleet
docker compose up -d simulator
echo "Fleet running. Watch it: docker compose logs -f fleet"
