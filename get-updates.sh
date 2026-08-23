#!/usr/bin/env sh
set -eu

SECRETS_FILE="./secrets"

if [ ! -f "$SECRETS_FILE" ]; then
  echo "Error: $SECRETS_FILE not found" >&2
  exit 1
fi

BOT_TOKEN="$(
  grep '^BOT_TOKEN=' "$SECRETS_FILE" \
    | head -n 1 \
    | cut -d= -f2-
)"

if [ -z "$BOT_TOKEN" ]; then
  echo "Error: BOT_TOKEN not found in $SECRETS_FILE" >&2
  exit 1
fi

curl -f -sS -X POST \
  "https://bot-api.zaloplatforms.com/bot${BOT_TOKEN}/getUpdates" \
  -H "Content-Type: application/json" \
  -d '{ "timeout": 30 }'

echo
