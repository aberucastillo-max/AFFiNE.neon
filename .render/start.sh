#!/bin/sh
set -eu

# Use the hostname Render assigns, unless AFFINE_SERVER_HOST is already set to a
# custom domain.
export AFFINE_SERVER_HOST="${AFFINE_SERVER_HOST:-${RENDER_EXTERNAL_HOSTNAME:-localhost}}"

# Free Render services have no persistent disk, so config comes from env vars.
mkdir -p "$HOME/.affine/config"
if [ -n "${AFFINE_CONFIG_JSON:-}" ]; then
  # Full config.json given as is.
  printf '%s\n' "$AFFINE_CONFIG_JSON" > "$HOME/.affine/config/config.json"
elif [ -n "${S3_ENDPOINT:-}" ]; then
  # Keep uploaded images, files and avatars in S3-compatible storage
  # (Neon Object Storage) instead of the container's temporary disk.
  node -e '
    const e = process.env;
    const storage = bucket => ({
      provider: "aws-s3",
      bucket,
      config: {
        endpoint: e.S3_ENDPOINT,
        region: e.S3_REGION || "us-east-2",
        forcePathStyle: true,
        credentials: {
          accessKeyId: e.S3_ACCESS_KEY_ID,
          secretAccessKey: e.S3_SECRET_ACCESS_KEY,
        },
      },
    });
    const config = {
      $schema: "https://github.com/toeverything/affine/releases/latest/download/config.schema.json",
      storages: {
        "blob.storage": storage(e.S3_BLOB_BUCKET || "affine-blobs"),
        "avatar.storage": storage(e.S3_AVATAR_BUCKET || "affine-avatars"),
      },
    };
    require("fs").writeFileSync(
      require("os").homedir() + "/.affine/config/config.json",
      JSON.stringify(config, null, 2) + "\n"
    );
  '
fi

# Generates the server private key on first boot (unless AFFINE_PRIVATE_KEY is
# set), then runs the Prisma and data migrations. Safe to run on every boot.
node ./scripts/self-host-predeploy.js

exec node ./dist/main.js
