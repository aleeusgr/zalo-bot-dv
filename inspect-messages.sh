#!/usr/bin/env sh
set -eu

MESSAGES_LOG="${MESSAGES_LOG:-./data/messages.jsonl}"

LIMIT=""
CHAT_ID=""
CHAT_TYPE=""
SINCE=""
UNTIL=""

usage() {
  echo "Usage: inspect-messages.sh [OPTIONS]"
  echo ""
  echo "Options:"
  echo "  --limit N            Show only the last N messages"
  echo "  --chat-id ID         Filter by chat ID"
  echo "  --chat-type TYPE     Filter by chat type (PRIVATE or GROUP)"
  echo "  --since DATETIME     Show messages after this ISO 8601 timestamp"
  echo "  --until DATETIME     Show messages before this ISO 8601 timestamp"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --limit)
      LIMIT="${2:?--limit requires a value}"
      shift 2
      ;;
    --chat-id)
      CHAT_ID="${2:?--chat-id requires a value}"
      shift 2
      ;;
    --chat-type)
      CHAT_TYPE="${2:?--chat-type requires a value}"
      shift 2
      ;;
    --since)
      SINCE="${2:?--since requires a value}"
      shift 2
      ;;
    --until)
      UNTIL="${2:?--until requires a value}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [ ! -f "$MESSAGES_LOG" ]; then
  echo "No messages logged yet." >&2
  exit 0
fi

FILTER="."

if [ -n "$CHAT_ID" ]; then
  FILTER="$FILTER | select(.chat_id == \"$CHAT_ID\")"
fi

if [ -n "$CHAT_TYPE" ]; then
  FILTER="$FILTER | select(.chat_type == \"$CHAT_TYPE\")"
fi

if [ -n "$SINCE" ]; then
  FILTER="$FILTER | select(.timestamp >= \"$SINCE\")"
fi

if [ -n "$UNTIL" ]; then
  FILTER="$FILTER | select(.timestamp <= \"$UNTIL\")"
fi

if [ -n "$LIMIT" ]; then
  jq -c "$FILTER" "$MESSAGES_LOG" | tail -n "$LIMIT"
else
  jq -c "$FILTER" "$MESSAGES_LOG"
fi
