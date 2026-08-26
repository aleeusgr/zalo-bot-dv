#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

  cp "$REPO_ROOT/ollama-generate-with-log.sh" \
     "$TEST_DIR/ollama-generate-with-log.sh"

  cd "$TEST_DIR"

  cat > curl <<'EOF_CURL'
#!/usr/bin/env sh

printf '%s\n' "$@" > curl.args

while [ "$#" -gt 0 ]; do
  if [ "$1" = "-d" ]; then
    shift
    printf '%s\n' "$1" > request.json
    break
  fi
  shift
done

cat <<'JSON'
{
  "model": "cogito",
  "response": "Hello from Ollama",
  "done": true,
  "done_reason": "stop"
}
JSON
EOF_CURL

  chmod +x ollama-generate-with-log.sh curl
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "sends prompt to configured Ollama model" {
  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  [ "$output" = "Hello from Ollama" ]
  [ "$(jq -r '.prompt' request.json)" = "hi" ]
  [ "$(jq -r '.model' request.json)" = "cogito" ]
  [ "$(jq -r '.stream' request.json)" = "false" ]
}

@test "calls local Ollama generate API by default" {
  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  grep -q 'http://127.0.0.1:11434/api/generate' curl.args
}

@test "supports overriding Ollama model and URL" {
  export OLLAMA_MODEL="llama-test"
  export OLLAMA_URL="http://ollama.test/generate"

  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  [ "$(jq -r '.model' request.json)" = "llama-test" ]
  grep -q 'http://ollama.test/generate' curl.args
}

@test "fails when Ollama response has no reply text" {
  cat > curl <<'EOF_CURL_EMPTY'
#!/usr/bin/env sh
printf '%s\n' '{"model":"cogito","done":true,"done_reason":"stop"}'
EOF_CURL_EMPTY
  chmod +x curl

  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Ollama returned no response."* ]]
}

@test "logs each successful Ollama generation as one JSONL record" {
  export OLLAMA_LOG="$TEST_DIR/ollama.jsonl"

  cat > curl <<'EOF_CURL_USAGE'
#!/usr/bin/env sh
cat <<'JSON'
{
  "model": "cogito",
  "created_at": "2026-08-25T05:00:00Z",
  "response": "Hello from Ollama",
  "done": true,
  "done_reason": "stop",
  "total_duration": 1000000000,
  "load_duration": 100000000,
  "prompt_eval_count": 12,
  "prompt_eval_duration": 200000000,
  "eval_count": 8,
  "eval_duration": 700000000
}
JSON
EOF_CURL_USAGE
  chmod +x curl

  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  [ "$(wc -l < "$OLLAMA_LOG")" -eq 1 ]
  [ "$(jq -r '.prompt' "$OLLAMA_LOG")" = "hi" ]
  [ "$(jq -r '.response' "$OLLAMA_LOG")" = "Hello from Ollama" ]
  [ "$(jq -r '.usage.prompt_tokens' "$OLLAMA_LOG")" = "12" ]
  [ "$(jq -r '.usage.response_tokens' "$OLLAMA_LOG")" = "8" ]
  [ "$(jq -r '.usage.total_tokens' "$OLLAMA_LOG")" = "20" ]
}

@test "creates the log directory when needed" {
  export OLLAMA_LOG="$TEST_DIR/logs/ollama.jsonl"

  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  [ -f "$OLLAMA_LOG" ]
}

@test "supports overriding the log path" {
  export OLLAMA_LOG="$TEST_DIR/custom.jsonl"

  run ./ollama-generate-with-log.sh "hi"

  [ "$status" -eq 0 ]
  [ -f "$TEST_DIR/custom.jsonl" ]
}
