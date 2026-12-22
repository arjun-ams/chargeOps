#!/usr/bin/env bash
# The demo copy of ChargeOps, with its own database. Your everyday data is not touched.
#   bash simulator/demo.sh          start it (stops the everyday copy)
#   bash simulator/demo.sh fresh    rebuild the demo data, so history ends today (on demo day)
#   bash simulator/demo.sh fault    KR-12 reports a fault
#   bash simulator/demo.sh clear    KR-12 is well again
#   bash simulator/demo.sh stop     stop it and start the everyday copy
set -euo pipefail
cd "$(dirname "$0")/.."
export MSYS_NO_PATHCONV=1
export COMPOSE_PROJECT_NAME=chargeops-demo

case "${1:-start}" in
  fault) exec bash simulator/fault.sh ;;
  clear) exec bash simulator/fault.sh clear ;;
  stop)
    docker compose --profile fleet stop
    COMPOSE_PROJECT_NAME=chargeops docker compose up -d
    exit ;;
  fresh)
    # Only the demo's own database and queue, so the history ends at today again.
    docker compose --profile fleet down
    docker volume rm chargeops-demo_pgdata chargeops-demo_redisdata
    ;;
  start) ;;
  *) echo "Use: bash simulator/demo.sh [start|fresh|fault|clear|stop]"; exit 1 ;;
esac

# Both copies use the same ports. Stopping keeps all of the everyday data.
COMPOSE_PROJECT_NAME=chargeops docker compose --profile fleet stop

echo "Starting the demo copy (the first time takes a few minutes)..."
source simulator/prepare.sh

# A sign-in password for the demo only, kept in .env, which is never committed.
if ! grep -qs '^DEMO_PASSWORD=.' .env; then
  echo "DEMO_PASSWORD=$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')" >> .env
fi
SEED_PASSWORD="$(grep '^DEMO_PASSWORD=' .env | tail -1 | cut -d= -f2- | tr -d '\r')"
export SEED_PASSWORD

docker compose run --rm -T -e SEED_PASSWORD web bin/rails db:seed >/dev/null
docker compose run --rm -T -e DEMO=1 web bin/rails runner db/demo.rb

docker compose up -d consumer worker css simulator
# WF-05 stays unplugged, so the demo has one charger that is offline.
FLEET="$(echo "$FLEET" | tr ',' '\n' | grep -v '^WF-05:' | paste -sd,)" docker compose --profile fleet up -d --force-recreate fleet

# The simulator starts with its plug half used, so it is set free.
sleep 15
bash simulator/fault.sh clear >/dev/null || echo "KR-12 was not reset; run: bash simulator/demo.sh clear"

echo
echo "Demo ready: http://localhost:3100"
echo "Sign in as admin@gmail.com, operator@gmail.com or viewer@gmail.com."
echo "The password is the DEMO_PASSWORD line in the .env file."
