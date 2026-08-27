#!/usr/bin/env sh
set -eu

MESSAGES_LOG="${MESSAGES_LOG:-./data/messages.jsonl}"

if [ $# -lt 6 ]; then
  echo "Usage: log-message.sh <chat_id> <chat_type> <sender_id> <sender_name> <message_id> <text>" >&2
  exit 1
fi

CHAT_ID="$1"
CHAT_TYPE="$2"
SENDER_ID="$3"
SENDER_NAME="$4"
MESSAGE_ID="$5"
TEXT="$6"

mkdir -p "$(dirname "$MESSAGES_LOG")"

TIMESTAMP="$(
  date -u +%Y-%m-%dT%H:%M:%SZ
)"

jq -cn \
  --arg timestamp "$TIMESTAMP" \
  --arg chat_id "$CHAT_ID" \
  --arg chat_type "$CHAT_TYPE" \
  --arg sender_id "$SENDER_ID" \
  --arg sender_name "$SENDER_NAME" \
  --arg message_id "$MESSAGE_ID" \
  --arg text "$TEXT" \
  '{
    timestamp: $timestamp,
    chat_id: $chat_id,
    chat_type: $chat_type,
    sender_id: $sender_id,
    sender_name: $sender_name,
    message_id: $message_id,
    text: $text
  }' >> "$MESSAGES_LOG"
