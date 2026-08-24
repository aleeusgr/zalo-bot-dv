#!/usr/bin/env sh
set -eu

while true; do
  echo "Waiting for update..."

  RESPONSE="$(./get-updates.sh)"

  TEXT="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.text // empty'
  )"

  CHAT_ID="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.from.id // empty'
  )"

  MESSAGE_ID="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.message_id // empty'
  )"

  if [ -z "$TEXT" ]; then
    echo "No text message in update."
    continue
  fi

  if [ -z "$CHAT_ID" ]; then
    echo "No sender ID in update."
    continue
  fi

  echo "message_id: $MESSAGE_ID"
  echo "from:       $CHAT_ID"
  echo "text:       $TEXT"

  REPLY="$(./ollama-generate.sh "$TEXT")"

  echo "reply:      $REPLY"

  ./send-message.sh "$CHAT_ID" "$REPLY"

  echo
 done
