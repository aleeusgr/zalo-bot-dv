#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"

  cp ./responder-loop.sh "$TEST_DIR/responder-loop.sh"
  cd "$TEST_DIR"

  cat > get-updates.sh <<'EOF_GET_UPDATES'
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
        "id": "chat-metadata-id",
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
EOF_GET_UPDATES

  cat > send-message.sh <<'EOF_SEND_MESSAGE'
#!/usr/bin/env sh
printf '%s\n' "$1" > sent-chat-id
printf '%s\n' "$2" > sent-text
EOF_SEND_MESSAGE

  cat > ollama-generate.sh <<'EOF_OLLAMA'
#!/usr/bin/env sh
printf '%s\n' "$1" > ollama-prompt
printf '%s\n' "Hello from Ollama"
EOF_OLLAMA

  chmod +x \
    responder-loop.sh \
    get-updates.sh \
    send-message.sh \
    ollama-generate.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "responder passes incoming Zalo text to response provider" {
  run ./responder-loop.sh

  [ "$status" -ne 0 ]
  [ "$(cat ollama-prompt)" = "hi" ]
}

@test "responder sends provider response to original sender" {
  run ./responder-loop.sh

  [ -f sent-chat-id ]
  [ -f sent-text ]
  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
  [ "$(cat sent-text)" = "Hello from Ollama" ]
}

@test "responder uses message.from.id rather than chat metadata" {
  run ./responder-loop.sh

  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
}

@test "responder does not reply to update without text" {
  cat > get-updates.sh <<'EOF_GET_UPDATES_NO_TEXT'
#!/usr/bin/env sh

if [ ! -f ./called ]; then
  touch ./called
  printf '%s\n' \
    '{"ok":true,"result":{"message":{"from":{"id":"chat-123"}}}}'
  exit 0
fi

exit 1
EOF_GET_UPDATES_NO_TEXT

  chmod +x get-updates.sh

  run ./responder-loop.sh

  [ ! -f ollama-prompt ]
  [ ! -f sent-chat-id ]
  [ ! -f sent-text ]
}
