#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  cp ./responder-loop.sh "$TEST_DIR/responder-loop.sh"
  cd "$TEST_DIR"

  #
  # First getUpdates call returns one Zalo message.
  # Second call exits non-zero, stopping responder-loop because of set -e.
  #
  cat > get-updates.sh <<'EOF'
#!/usr/bin/env sh

COUNT_FILE="./get-updates.count"

if [ ! -f "$COUNT_FILE" ]; then
  printf '1\n' > "$COUNT_FILE"

  cat <<'JSON'
{
  "ok": true,
  "result": {
    "message": {
      "chat": {
        "id": "38cb2a30146efd30a47f",
        "chat_type": "PRIVATE"
      },
      "text": "hi",
      "message_id": "message-123",
      "from": {
        "id": "38cb2a30146efd30a47f",
        "is_bot": false,
        "display_name": "Alex"
      }
    },
    "event_name": "message.text.received"
  },
  "error_code": 0
}
JSON

  exit 0
fi

exit 1
EOF

  #
  # Capture what responder-loop tries to send.
  #
  cat > send-message.sh <<'EOF'
#!/usr/bin/env sh
printf '%s\n' "$1" > sent-chat-id
printf '%s\n' "$2" > sent-text
EOF

  #
  # Fake the Ollama HTTP request.
  #
  cat > curl <<'EOF'
#!/usr/bin/env sh

printf '%s\n' "$@" > ollama-curl.args

while [ "$#" -gt 0 ]; do
  if [ "$1" = "-d" ]; then
    shift
    printf '%s\n' "$1" > ollama-request.json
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
EOF

  chmod +x \
    responder-loop.sh \
    get-updates.sh \
    send-message.sh \
    curl
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "responder extracts incoming Zalo text and sends it to Ollama" {
  run ./responder-loop.sh

  [ "$status" -ne 0 ]

  run jq -r '.prompt' ollama-request.json

  [ "$status" -eq 0 ]
  [ "$output" = "hi" ]
}

@test "responder sends Ollama response to original sender" {
  run ./responder-loop.sh

  [ -f sent-chat-id ]
  [ -f sent-text ]

  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
  [ "$(cat sent-text)" = "Hello from Ollama" ]
}

@test "responder calls local Ollama API" {
  run ./responder-loop.sh

  grep -q \
    'http://127.0.0.1:11434/api/generate' \
    ollama-curl.args
}

@test "responder uses message.from.id rather than chat metadata" {
  run ./responder-loop.sh

  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
}

@test "responder does not reply to update without text" {
  cat > get-updates.sh <<'EOF'
#!/usr/bin/env sh

if [ ! -f ./called ]; then
  touch ./called
  printf '%s\n' \
    '{"ok":true,"result":{"message":{"from":{"id":"chat-123"}}}}'
  exit 0
fi

exit 1
EOF

  chmod +x get-updates.sh

  run ./responder-loop.sh

  [ ! -f sent-chat-id ]
  [ ! -f sent-text ]
}
