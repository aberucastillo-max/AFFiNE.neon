#!/bin/sh
set -eu

# Use the hostname Render assigns, unless AFFINE_SERVER_HOST is already set to a
# custom domain.
export AFFINE_SERVER_HOST="${AFFINE_SERVER_HOST:-${RENDER_EXTERNAL_HOSTNAME:-localhost}}"

# Free Render services have no persistent disk: config comes from env vars.
if [ -n "${AFFINE_CONFIG_JSON:-}" ]; then
  mkdir -p "$HOME/.affine/config"
  printf '%s\n' "$AFFINE_CONFIG_JSON" > "$HOME/.affine/config/config.json"
fi

# Generates the server private key on first boot (unless AFFINE_PRIVATE_KEY is
# set), then runs the Prisma and data migrations. Safe to run on every boot.
node ./scripts/self-host-predeploy.js

exec node ./dist/main.js
