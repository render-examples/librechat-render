#!/bin/sh
# Start script for LibreChat on Render. Runs as root, then drops to `node`.
set -eu

# hex_from <seed> <chars>: derive a stable hex string from a generated secret.
# LibreChat needs CREDS_KEY (64 hex chars) and CREDS_IV (32 hex chars).
# Render's generateValue makes base64-style strings, so we hash them.
hex_from() {
  node -e 'process.stdout.write(require("crypto").createHash("sha256").update(process.argv[1]).digest("hex").slice(0, Number(process.argv[2])))' "$1" "$2"
}

is_hex() { printf '%s' "$1" | grep -Eq "^[0-9a-fA-F]{$2}\$"; }

if ! is_hex "${CREDS_KEY:-}" 64; then
  : "${CREDS_SEED:?CREDS_SEED or a 64-char hex CREDS_KEY is required}"
  CREDS_KEY=$(hex_from "key:$CREDS_SEED" 64)
fi
if ! is_hex "${CREDS_IV:-}" 32; then
  : "${CREDS_SEED:?CREDS_SEED or a 32-char hex CREDS_IV is required}"
  CREDS_IV=$(hex_from "iv:$CREDS_SEED" 32)
fi
export CREDS_KEY CREDS_IV

# MongoDB: build the URI from the private service's host and generated password.
if [ -z "${MONGO_URI:-}" ]; then
  : "${MONGO_HOST:?MONGO_HOST is required when MONGO_URI is not set}"
  : "${MONGO_PASSWORD:?MONGO_PASSWORD is required when MONGO_URI is not set}"
  pw=$(node -e 'process.stdout.write(encodeURIComponent(process.argv[1]))' "$MONGO_PASSWORD")
  MONGO_URI="mongodb://${MONGO_USER:-librechat}:${pw}@${MONGO_HOST}:27017/LibreChat?authSource=admin"
  export MONGO_URI
fi

# Meilisearch: Render gives host:port; LibreChat wants a URL.
if [ -z "${MEILI_HOST:-}" ] && [ -n "${MEILI_HOSTPORT:-}" ]; then
  export MEILI_HOST="http://${MEILI_HOSTPORT}"
fi

# Public URL: default to the service's onrender.com URL.
# Set DOMAIN_CLIENT/DOMAIN_SERVER yourself when you add a custom domain.
if [ -n "${RENDER_EXTERNAL_URL:-}" ]; then
  export DOMAIN_CLIENT="${DOMAIN_CLIENT:-$RENDER_EXTERNAL_URL}"
  export DOMAIN_SERVER="${DOMAIN_SERVER:-$RENDER_EXTERNAL_URL}"
fi

# Persistent disk: keep uploads and avatars on it.
if [ -n "${STORAGE_DIR:-}" ] && [ -d "$STORAGE_DIR" ]; then
  mkdir -p "$STORAGE_DIR/uploads" "$STORAGE_DIR/images"
  chown -R node:node "$STORAGE_DIR"
  for pair in "/app/uploads:uploads" "/app/client/public/images:images"; do
    target=${pair%%:*}
    name=${pair##*:}
    if [ ! -L "$target" ]; then
      rm -rf "$target"
      ln -s "$STORAGE_DIR/$name" "$target"
      chown -h node:node "$target"
    fi
  done
fi

cd /app
exec su-exec node npm run backend
