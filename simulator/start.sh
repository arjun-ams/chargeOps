#!/bin/sh
# Runs inside the simulator container. With a secret, the charger logs in with its own password.
set -e

set -- --cp-id "$CHARGER_ID" --ws-url ws://gateway:9000/ocpp/

if [ -n "$SIM_SECRET" ]; then
  # Same sum as Simulation::ChargerKey in the Rails app.
  key=$(node -e 'const c=require("crypto");process.stdout.write(c.createHmac("sha256",process.env.SIM_SECRET).update(process.env.CHARGER_ID).digest("hex").slice(0,40))')
  set -- "$@" --security-profile 1 --authorization-key "$key"
fi

exec /usr/local/bin/entrypoint.sh "$@"
