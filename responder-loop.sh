#!/usr/bin/env sh
set -eu

GET_UPDATES="${GET_UPDATES:-./get-updates.sh}"
SEND_MESSAGE="${SEND_MESSAGE:-./send-message.sh}"
OLLAMA_GENERATE="${OLLAMA_GENERATE:-./ollama-generate.sh}"
LOG_MESSAGE="${LOG_MESSAGE:-./log-message.sh}"

while true; do
  echo "Waiting for update..."

  RESPONSE="$($GET_UPDATES)"

  TEXT="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.text // empty'
  )"

  CHAT_ID="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.chat.id // empty'
  )"

  CHAT_TYPE="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.chat.chat_type // empty'
  )"

  SENDER_ID="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.from.id // empty'
  )"

  SENDER_NAME="$(
    printf '%s' "$RESPONSE" \
      | jq -r '.result.message.from.display_name // empty'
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
    echo "No chat ID in update."
    continue
  fi

  echo "message_id: $MESSAGE_ID"
  echo "chat:       $CHAT_ID ($CHAT_TYPE)"
  echo "from:       $SENDER_ID ($SENDER_NAME)"
  echo "text:       $TEXT"

  $LOG_MESSAGE "$CHAT_ID" "$CHAT_TYPE" "$SENDER_ID" "$SENDER_NAME" "$MESSAGE_ID" "$TEXT"

  echo "Sending to Ollama..."

  REPLY="$(
    $OLLAMA_GENERATE "$TEXT"
  )"

  if [ -z "$REPLY" ]; then
    echo "Ollama returned no reply."
    continue
  fi

  echo "reply:      $REPLY"

  $SEND_MESSAGE "$CHAT_ID" "$REPLY"

  echo
done
