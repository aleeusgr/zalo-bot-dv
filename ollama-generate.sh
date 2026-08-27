#!/usr/bin/env sh
set -eu

OLLAMA_URL="${OLLAMA_URL:-http://127.0.0.1:11434/api/generate}"
OLLAMA_MODEL="${OLLAMA_MODEL:-cogito}"

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <prompt>" >&2
  exit 2
fi

PROMPT="$1"

RESPONSE="$(
  curl -f -sS \
    "$OLLAMA_URL" \
    -H "Content-Type: application/json" \
    -d "$(
      jq -n \
        --arg model "$OLLAMA_MODEL" \
        --arg prompt "$PROMPT" \
        '{
          model: $model,
          prompt: $prompt,
          stream: false
        }'
    )"
)"

REPLY="$(
  printf '%s' "$RESPONSE" \
    | jq -r '.response // empty'
)"

if [ -z "$REPLY" ]; then
  echo "Ollama returned no response." >&2
  echo "Raw Ollama response:" >&2
  printf '%s\n' "$RESPONSE" >&2
  exit 1
fi

printf '%s\n' "$REPLY"
