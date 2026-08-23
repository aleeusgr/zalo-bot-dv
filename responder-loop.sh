#!/usr/bin/env sh
set -eu

while true; do
  echo "Waiting for update..."

  RESPONSE="$(./get-updates.sh)"

  echo "Raw response:"
  printf '%s\n' "$RESPONSE"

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

  REVERSED_TEXT="$(printf '%s' "$TEXT" | rev)"

  echo "reply:      $REVERSED_TEXT"

  ./send-message.sh "$CHAT_ID" "$REVERSED_TEXT"

  echo
done
