#!/usr/bin/env sh
set -eu

OLLAMA_URL="${OLLAMA_URL:-http://127.0.0.1:11434/api/generate}"
OLLAMA_MODEL="${OLLAMA_MODEL:-cogito}"
OLLAMA_LOG="${OLLAMA_LOG:-./data/ollama.jsonl}"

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

LOG_DIR="$(dirname "$OLLAMA_LOG")"
mkdir -p "$LOG_DIR"

printf '%s' "$RESPONSE" | jq -c \
  --arg logged_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg prompt "$PROMPT" \
  '{
    logged_at: $logged_at,
    model: .model,
    created_at: .created_at,
    prompt: $prompt,
    response: .response,
    done: .done,
    done_reason: .done_reason,
    usage: {
      prompt_tokens: (.prompt_eval_count // 0),
      response_tokens: (.eval_count // 0),
      total_tokens: ((.prompt_eval_count // 0) + (.eval_count // 0))
    },
    timing_ns: {
      total: (.total_duration // null),
      load: (.load_duration // null),
      prompt_eval: (.prompt_eval_duration // null),
      eval: (.eval_duration // null)
    }
  }' >> "$OLLAMA_LOG"

printf '%s\n' "$REPLY"
