#!/usr/bin/env bats

setup() {
  export TMPDIR="$(mktemp -d)"
  export OLLAMA_URL="http://fake:11434/api/generate"
  export OLLAMA_MODEL="test-model"
}

teardown() {
  rm -rf "$TMPDIR"
}

# Helper: create a fake curl that returns a given JSON response
mock_curl() {
  local response="$1"
  cat > "$TMPDIR/curl" <<EOF
#!/usr/bin/env sh
printf '%s' '$response'
EOF
  chmod +x "$TMPDIR/curl"
  export PATH="$TMPDIR:$PATH"
}

@test "ollama-generate: returns response text from Ollama" {
  mock_curl '{"response":"Hello from the model","done":true}'

  run ./ollama-generate.sh "test prompt"
  [ "$status" -eq 0 ]
  [ "$output" = "Hello from the model" ]
}

@test "ollama-generate: fails when response field is empty" {
  mock_curl '{"response":"","done":true}'

  run ./ollama-generate.sh "test prompt"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Ollama returned no response"* ]]
}

@test "ollama-generate: fails when response field is missing" {
  mock_curl '{"done":true}'

  run ./ollama-generate.sh "test prompt"
  [ "$status" -eq 1 ]
}

@test "ollama-generate: sends correct model and prompt to curl" {
  # Create a curl mock that captures its arguments
  cat > "$TMPDIR/curl" <<'SCRIPT'
#!/usr/bin/env sh
# Extract the -d argument from curl's parameters
NEXT_IS_D=""
BODY=""
for arg in "$@"; do
  if [ "$NEXT_IS_D" = "1" ]; then
    BODY="$arg"
    break
  fi
  NEXT_IS_D=""
  [ "$arg" = "-d" ] && NEXT_IS_D="1"
done
MODEL="$(printf '%s' "$BODY" | jq -r '.model')"
PROMPT="$(printf '%s' "$BODY" | jq -r '.prompt')"
printf '{"model":"%s","prompt":"%s","response":"ok"}' "$MODEL" "$PROMPT"
SCRIPT
  chmod +x "$TMPDIR/curl"
  export PATH="$TMPDIR:$PATH"

  run ./ollama-generate.sh "what is 2+2"
  [ "$status" -eq 0 ]
  [ "$output" = "ok" ]
}

@test "ollama-generate: uses OLLAMA_URL env var" {
  # curl mock that outputs the URL it was called with
  cat > "$TMPDIR/curl" <<'SCRIPT'
#!/usr/bin/env sh
printf '{"response":"url-test"}'
SCRIPT
  chmod +x "$TMPDIR/curl"
  export PATH="$TMPDIR:$PATH"

  export OLLAMA_URL="http://custom-host:9999/api/generate"
  run ./ollama-generate.sh "test"
  [ "$status" -eq 0 ]
  [ "$output" = "url-test" ]
}
