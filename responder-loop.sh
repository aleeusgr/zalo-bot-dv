#!/usr/bin/env sh
set -eu

OLLAMA_MODEL="cogito"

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

  echo "Sending to Ollama..."

  OLLAMA_RESPONSE="$(
    curl -f -sS \
      "http://127.0.0.1:11434/api/generate" \
      -H "Content-Type: application/json" \
      -d "$(
        jq -n \
          --arg model "$OLLAMA_MODEL" \
          --arg prompt "$TEXT" \
          '{
            model: $model,
            prompt: $prompt,
            stream: false
          }'
      )"
  )"

  REPLY="$(
    printf '%s' "$OLLAMA_RESPONSE" \
      | jq -r '.response // empty'
  )"

  if [ -z "$REPLY" ]; then
    echo "Ollama returned no response."
    echo "Raw Ollama response:"
    printf '%s\n' "$OLLAMA_RESPONSE"
    continue
  fi

  echo "reply:      $REPLY"

  ./send-message.sh "$CHAT_ID" "$REPLY"

  echo
done
