# Sourced by fleet.sh and repeat.sh: a local secret, the services, and the chargers' passwords.
export MSYS_NO_PATHCONV=1

# A random secret for this computer only. .env is never committed.
if ! grep -qs '^SIM_SECRET=.' .env; then
  echo "SIM_SECRET=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')" >> .env
  echo "Created a local simulator secret in .env"
fi

docker compose up -d --wait web
docker compose up -d --build gateway
FLEET="$(docker compose run --rm -T web bin/rails "simulator:prepare_fleet[${SIM_CHARGER:-KR-12}]" | tail -1 | tr -d '\r')"
