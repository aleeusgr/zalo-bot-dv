#!/usr/bin/env sh
set -eu

OLLAMA_URL="http://127.0.0.1:11434"
OLLAMA_MODEL="${OLLAMA_MODEL:-cogito}"

VERBOSE=0

if [ "${1:-}" = "-v" ] || [ "${1:-}" = "--verbose" ]; then
  VERBOSE=1
  shift
fi

PROMPT="${1:-Hello. Reply with one short sentence.}"

RESPONSE="$(
  curl -f -sS \
    "$OLLAMA_URL/api/generate" \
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

DONE="$(
  printf '%s' "$RESPONSE" \
    | jq -r '.done // false'
)"

DONE_REASON="$(
  printf '%s' "$RESPONSE" \
    | jq -r '.done_reason // empty'
)"

if [ "$VERBOSE" -eq 1 ]; then
  echo "Model:  $OLLAMA_MODEL"
  echo "Prompt: $PROMPT"
  echo
  echo "Raw response:"
  printf '%s\n' "$RESPONSE" | jq
  echo
fi

if [ "$DONE" = "true" ] && [ "$DONE_REASON" = "stop" ]; then
  echo "Ollama test succeeded."
  exit 0
fi

echo "Ollama test failed." >&2

if [ "$VERBOSE" -eq 0 ]; then
  echo "done=$DONE" >&2
  echo "done_reason=$DONE_REASON" >&2
fi

exit 1
