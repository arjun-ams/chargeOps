#!/usr/bin/env bash
# Check that a repeated StartTransaction makes one session, on the running system. From Git Bash:
#   bash simulator/repeat.sh
# It uses a fleet charger, so stop the fleet first: docker compose stop fleet
set -euo pipefail
cd "$(dirname "$0")/.."
source simulator/prepare.sh

FLEET="$FLEET" docker compose --profile fleet run --rm -T fleet bundle exec ruby /fleet/repeat.rb
