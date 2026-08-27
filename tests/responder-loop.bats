#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"

  cp ./responder-loop.sh "$TEST_DIR/responder-loop.sh"
  cd "$TEST_DIR"

  cat > get-updates.sh <<'EOF_GET_UPDATES'
#!/usr/bin/env sh
printf '%s\n' '1' >> get-updates.calls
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
EOF_GET_UPDATES

  cat > send-message.sh <<'EOF_SEND_MESSAGE'
#!/usr/bin/env sh
printf '%s\n' "$1" > sent-chat-id
printf '%s\n' "$2" > sent-text
EOF_SEND_MESSAGE

  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA'
#!/usr/bin/env sh
printf '%s\n' "$1" > ollama-prompt
printf '%s\n' "Hello from Ollama"
EOF_OLLAMA

  cat > reservation-parse.sh <<'EOF_RESERVATION_PARSE'
#!/usr/bin/env sh
printf '%s\n' "$1" > reservation-input
printf '%s\n' '{"intent":"not_reservation","date":null,"time":null,"party_size":null,"name":null,"needs_clarification":[]}'
EOF_RESERVATION_PARSE

  cat > reservation-session.sh <<'EOF_RESERVATION_SESSION'
#!/usr/bin/env sh
printf '%s\n' "$*" >> reservation-session.calls
exit 1
EOF_RESERVATION_SESSION

  chmod +x \
    responder-loop.sh \
    get-updates.sh \
    send-message.sh \
    ollama-generate-with-log.sh \
    reservation-parse.sh \
    reservation-session.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "one-shot mode polls exactly once" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(wc -l < get-updates.calls)" -eq 1 ]
}

@test "responder loads reservation session by sender ID before parsing" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat reservation-session.calls)" = "load 38cb2a30146efd30a47f" ]
}

@test "responder passes incoming text to reservation parser first" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat reservation-input)" = "hi" ]
}

@test "non-reservation falls back to general Ollama response" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat ollama-prompt)" = "hi" ]
  [ "$(cat sent-text)" = "Hello from Ollama" ]
}

@test "complete reservation produces structured confirmation" {
  cat > reservation-parse.sh <<'EOF_RESERVATION_COMPLETE'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"reservation","date":"2026-08-26","time":"19:30","party_size":4,"name":"Alex","needs_clarification":[]}'
EOF_RESERVATION_COMPLETE
  chmod +x reservation-parse.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-text)" = "Reservation understood: 4 people on 2026-08-26 at 19:30, name Alex." ]
  [ ! -f ollama-prompt ]
}

@test "incomplete reservation asks for missing fields" {
  cat > reservation-parse.sh <<'EOF_RESERVATION_INCOMPLETE'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"reservation","date":"2026-08-26","time":null,"party_size":null,"name":null,"needs_clarification":["time","party_size"]}'
EOF_RESERVATION_INCOMPLETE
  chmod +x reservation-parse.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-text)" = "I can help with your reservation. Please clarify: time, party_size." ]
  [ ! -f ollama-prompt ]
}

@test "unclear intent asks whether customer wants a reservation" {
  cat > reservation-parse.sh <<'EOF_RESERVATION_UNCLEAR'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"unclear","date":null,"time":null,"party_size":null,"name":null,"needs_clarification":[]}'
EOF_RESERVATION_UNCLEAR
  chmod +x reservation-parse.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-text)" = "Are you trying to make a table reservation?" ]
  [ ! -f ollama-prompt ]
}

@test "responder sends reply to original sender" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
}

@test "responder uses message.from.id rather than chat metadata" {
  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-chat-id)" = "38cb2a30146efd30a47f" ]
}

@test "responder does not reply to update without text" {
  cat > get-updates.sh <<'EOF_GET_UPDATES_NO_TEXT'
#!/usr/bin/env sh
printf '%s\n' '{"ok":true,"result":{"message":{"from":{"id":"chat-123"}}}}'
EOF_GET_UPDATES_NO_TEXT
  chmod +x get-updates.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ ! -f reservation-input ]
  [ ! -f ollama-prompt ]
  [ ! -f sent-chat-id ]
  [ ! -f sent-text ]
}

@test "responder does not reply to update without sender ID" {
  cat > get-updates.sh <<'EOF_GET_UPDATES_NO_SENDER'
#!/usr/bin/env sh
printf '%s\n' '{"ok":true,"result":{"message":{"text":"hi"}}}'
EOF_GET_UPDATES_NO_SENDER
  chmod +x get-updates.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ ! -f reservation-input ]
  [ ! -f ollama-prompt ]
  [ ! -f sent-chat-id ]
  [ ! -f sent-text ]
}

@test "unknown option fails without polling" {
  run ./responder-loop.sh --bad-option

  [ "$status" -eq 2 ]
  [ ! -f get-updates.calls ]
}

@test "responder calculates missing fields from merged reservation state" {
  cat > reservation-session.sh <<'EOF_RESERVATION_SESSION_MERGED_REPLY'
#!/usr/bin/env sh
case "$1" in
  load)
    printf '%s\n' '{"date":"2026-08-26","time":null,"party_size":4,"name":null}'
    ;;
  save)
    exit 0
    ;;
esac
EOF_RESERVATION_SESSION_MERGED_REPLY

  cat > reservation-parse.sh <<'EOF_RESERVATION_PARSE_MERGED_REPLY'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"reservation","date":null,"time":"19:30","party_size":null,"name":null,"needs_clarification":["date","party_size"]}'
EOF_RESERVATION_PARSE_MERGED_REPLY

  chmod +x reservation-session.sh reservation-parse.sh

  run ./responder-loop.sh --once

  [ "$status" -eq 0 ]
  [ "$(cat sent-text)" = "Reservation understood: 4 people on 2026-08-26 at 19:30." ]
}
