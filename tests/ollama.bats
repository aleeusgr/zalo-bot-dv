#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  cp ./test-ollama.sh "$TEST_DIR/test-ollama.sh"
  cd "$TEST_DIR"

  cat > curl <<'EOF'
#!/usr/bin/env sh

printf '%s\n' "$@" > curl.args

while [ "$#" -gt 0 ]; do
  if [ "$1" = "-d" ]; then
    shift
    printf '%s\n' "$1" > curl.body
    break
  fi
  shift
done

cat <<'JSON'
{
  "model": "cogito",
  "created_at": "2026-08-23T04:01:12.935186882Z",
  "response": "Hi! I'm ready to help whenever you need it.",
  "done": true,
  "done_reason": "stop"
}
JSON
EOF

  chmod +x curl test-ollama.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "ollama test succeeds on done true and stop reason" {
  run ./test-ollama.sh

  [ "$status" -eq 0 ]
  [ "$output" = "Ollama test succeeded." ]
}

@test "ollama test calls local Ollama endpoint" {
  run ./test-ollama.sh

  grep -q \
    'http://127.0.0.1:11434/api/generate' \
    curl.args
}

@test "ollama test uses cogito by default" {
  run ./test-ollama.sh

  run jq -r '.model' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "cogito" ]
}

@test "ollama test sends default prompt" {
  run ./test-ollama.sh

  run jq -r '.prompt' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "Hello. Reply with one short sentence." ]
}

@test "ollama test accepts custom prompt" {
  run ./test-ollama.sh "Say hello"

  run jq -r '.prompt' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "Say hello" ]
}

@test "ollama test accepts model from environment" {
  run env OLLAMA_MODEL="qwen2.5" ./test-ollama.sh

  run jq -r '.model' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "qwen2.5" ]
}

@test "ollama test fails when done is false" {
  cat > curl <<'EOF'
#!/usr/bin/env sh

cat <<'JSON'
{
  "model": "cogito",
  "response": "",
  "done": false,
  "done_reason": ""
}
JSON
EOF

  chmod +x curl

  run ./test-ollama.sh

  [ "$status" -ne 0 ]
  [[ "$output" == *"Ollama test failed."* ]]
}

@test "ollama test fails when done reason is not stop" {
  cat > curl <<'EOF'
#!/usr/bin/env sh

cat <<'JSON'
{
  "model": "cogito",
  "response": "partial",
  "done": true,
  "done_reason": "length"
}
JSON
EOF

  chmod +x curl

  run ./test-ollama.sh

  [ "$status" -ne 0 ]
  [[ "$output" == *"Ollama test failed."* ]]
}

@test "verbose mode shows raw response" {
  run ./test-ollama.sh --verbose "Say hello"

  [ "$status" -eq 0 ]
  [[ "$output" == *"Model:  cogito"* ]]
  [[ "$output" == *"Prompt: Say hello"* ]]
  [[ "$output" == *'"done": true'* ]]
  [[ "$output" == *'"done_reason": "stop"'* ]]
  [[ "$output" == *"Ollama test succeeded."* ]]
}
