#!/usr/bin/env sh
set -eu

usage() {
  printf 'Usage: %s [--once]\n' "$0" >&2
}

process_update() {
  RESPONSE="$1"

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
    return 0
  fi

  if [ -z "$CHAT_ID" ]; then
    echo "No sender ID in update."
    return 0
  fi

  echo "message_id: $MESSAGE_ID"
  echo "from:       $CHAT_ID"
  echo "text:       $TEXT"

  REPLY="$(./ollama-generate.sh "$TEXT")"

  echo "reply:      $REPLY"

  ./send-message.sh "$CHAT_ID" "$REPLY"
  echo
}

poll_once() {
  echo "Waiting for update..."
  RESPONSE="$(./get-updates.sh)"
  process_update "$RESPONSE"
}

main() {
  case "${1-}" in
    "")
      while true; do
        poll_once
      done
      ;;
    --once)
      poll_once
      ;;
    *)
      usage
      return 2
      ;;
  esac
}

main "$@"
