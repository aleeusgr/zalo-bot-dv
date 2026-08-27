#!/usr/bin/env sh
set -eu

LOG_FILE="${OLLAMA_LOG:-./data/ollama.jsonl}"

usage() {
  cat <<EOF
Usage: $0 [summary|tail|tokens|models]

Commands:
  summary   Show basic log statistics
  tail      Show the last 10 records
  tokens    Show token usage totals
  models    Show calls grouped by model

Environment:
  OLLAMA_LOG   Override log file path
EOF
}

require_log() {
  if [ ! -f "$LOG_FILE" ]; then
    echo "Log file not found: $LOG_FILE" >&2
    exit 1
  fi
}

summary() {
  require_log

  LINES="$(wc -l < "$LOG_FILE" | tr -d ' ')"
  SIZE="$(du -h "$LOG_FILE" | cut -f1)"

  echo "file:    $LOG_FILE"
  echo "records: $LINES"
  echo "size:    $SIZE"

  if [ "$LINES" -gt 0 ]; then
    echo
    echo "first:"
    head -n 1 "$LOG_FILE" | jq .

    echo
    echo "last:"
    tail -n 1 "$LOG_FILE" | jq .
  fi
}

tail_log() {
  require_log
  tail -n 10 "$LOG_FILE" | jq .
}

tokens() {
  require_log

  jq -s '
    {
      requests: length,
      prompt_tokens: ([.[].usage.prompt_tokens // 0] | add),
      response_tokens: ([.[].usage.response_tokens // 0] | add),
      total_tokens: ([.[].usage.total_tokens // 0] | add)
    }
  ' "$LOG_FILE"
}

models() {
  require_log

  jq -r '.model // "unknown"' "$LOG_FILE" \
    | sort \
    | uniq -c \
    | sort -nr
}

case "${1:-summary}" in
  summary)
    summary
    ;;
  tail)
    tail_log
    ;;
  tokens)
    tokens
    ;;
  models)
    models
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac
