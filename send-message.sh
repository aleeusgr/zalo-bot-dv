#!/usr/bin/env sh
set -eu

SECRETS_FILE="./secrets"
DEFAULT_CHAT_ID="abc.xyz"
DEFAULT_TEXT="Hello"

CHAT_ID="${1:-$DEFAULT_CHAT_ID}"
TEXT="${2:-$DEFAULT_TEXT}"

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
  "https://bot-api.zaloplatforms.com/bot${BOT_TOKEN}/sendMessage" \
  -H "Content-Type: application/json" \
  -d "$(
    jq -n \
      --arg chat_id "$CHAT_ID" \
      --arg text "$TEXT" \
      '{chat_id: $chat_id, text: $text}'
  )"

echo
