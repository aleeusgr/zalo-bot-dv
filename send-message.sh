#!/usr/bin/env sh
set -eu

SECRETS_FILE="./secrets"
DEFAULT_CHAT_ID="abc.xyz"

CHAT_ID="${1:-$8569851637774055645}"

if [ ! -f "$SECRETS_FILE" ]; then
  echo "Error: $SECRETS_FILE not found" >&2
  exit 1
fi

# Expected format in ./secrets:
# BOT_TOKEN=your_token_here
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
  "https://bot-api.zaloplatforms.com/bot${BOT_TOKEN}/sendMessage" \
  -H "Content-Type: application/json" \
  -d "$(printf '{"chat_id":"%s","text":"Hello"}' "$CHAT_ID")"

echo
