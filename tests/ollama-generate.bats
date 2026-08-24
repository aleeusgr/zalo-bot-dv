#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  cp ./ollama-generate.sh "$TEST_DIR/ollama-generate.sh"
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

  chmod +x ollama-generate.sh curl
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "sends prompt to configured Ollama model" {
  run ./ollama-generate.sh "hi"

  [ "$status" -eq 0 ]
  [ "$output" = "Hello from Ollama" ]
  [ "$(jq -r '.prompt' request.json)" = "hi" ]
  [ "$(jq -r '.model' request.json)" = "cogito" ]
  [ "$(jq -r '.stream' request.json)" = "false" ]
}

@test "calls local Ollama generate API by default" {
  run ./ollama-generate.sh "hi"

  [ "$status" -eq 0 ]
  grep -q 'http://127.0.0.1:11434/api/generate' curl.args
}

@test "supports overriding Ollama model and URL" {
  export OLLAMA_MODEL="llama-test"
  export OLLAMA_URL="http://ollama.test/generate"

  run ./ollama-generate.sh "hi"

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

  run ./ollama-generate.sh "hi"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Ollama returned no response."* ]]
}
