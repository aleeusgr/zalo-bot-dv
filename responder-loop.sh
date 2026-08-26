#!/usr/bin/env sh
set -eu

usage() {
  printf 'Usage: %s [--once]\n' "$0" >&2
}

add_reservation_clarification_state() {
  STATE="$1"

  printf '%s' "$STATE" | jq -c '
    . + {
      intent: "reservation",
      needs_clarification: [
        if .date == null then "date" else empty end,
        if .time == null then "time" else empty end,
        if .party_size == null then "party_size" else empty end
      ]
    }
  '
}

merge_reservation_state() {
  CURRENT="$1"
  PROPOSED="$2"

  jq -cn \
    --argjson current "$CURRENT" \
    --argjson proposed "$PROPOSED" '
      $current + {
        date: ($proposed.date // $current.date // null),
        time: ($proposed.time // $current.time // null),
        party_size: ($proposed.party_size // $current.party_size // null),
        name: ($proposed.name // $current.name // null)
      }
    '
}

format_reservation_reply() {
  PARSED="$1"

  INTENT="$(printf '%s' "$PARSED" | jq -r '.intent')"

  case "$INTENT" in
    reservation)
      MISSING="$(printf '%s' "$PARSED" | jq -r '.needs_clarification | join(", ")')"

      if [ -n "$MISSING" ]; then
        printf 'I can help with your reservation. Please clarify: %s.\n' "$MISSING"
        return 0
      fi

      DATE="$(printf '%s' "$PARSED" | jq -r '.date')"
      TIME="$(printf '%s' "$PARSED" | jq -r '.time')"
      PARTY_SIZE="$(printf '%s' "$PARSED" | jq -r '.party_size')"
      NAME="$(printf '%s' "$PARSED" | jq -r '.name // empty')"

      if [ -n "$NAME" ]; then
        printf 'Reservation understood: %s people on %s at %s, name %s.\n' \
          "$PARTY_SIZE" "$DATE" "$TIME" "$NAME"
      else
        printf 'Reservation understood: %s people on %s at %s.\n' \
          "$PARTY_SIZE" "$DATE" "$TIME"
      fi
      ;;
    unclear)
      printf 'Are you trying to make a table reservation?\n'
      ;;
    *)
      return 1
      ;;
  esac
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

  ACTIVE_SESSION="$(./reservation-session.sh load "$CHAT_ID" 2>/dev/null || true)"

  PARSED="$(./reservation-parse.sh "$TEXT")"
  INTENT="$(printf '%s' "$PARSED" | jq -r '.intent')"

  REPLY_STATE="$PARSED"

  if [ "$INTENT" = "reservation" ] && [ -n "$ACTIVE_SESSION" ]; then
    MERGED_SESSION="$(merge_reservation_state "$ACTIVE_SESSION" "$PARSED")"
    ./reservation-session.sh save "$CHAT_ID" "$MERGED_SESSION"
  
    REPLY_STATE="$(add_reservation_clarification_state "$MERGED_SESSION")"
  fi

  if [ "$INTENT" = "not_reservation" ]; then
    REPLY="$(./ollama-generate-with-log.sh "$TEXT")"
  else
    REPLY="$(format_reservation_reply "$REPLY_STATE")"
  fi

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
