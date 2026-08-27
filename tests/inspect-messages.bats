#!/usr/bin/env bats

setup() {
  export TMPDIR="$(mktemp -d)"
  export MESSAGES_LOG="$TMPDIR/messages.jsonl"

  # Create a sample message log
  cat > "$MESSAGES_LOG" <<'EOF'
{"timestamp":"2026-08-27T08:00:00Z","chat_id":"chat1","chat_type":"GROUP","sender_id":"u1","sender_name":"An","message_id":"m1","text":"Hello everyone"}
{"timestamp":"2026-08-27T09:00:00Z","chat_id":"chat2","chat_type":"PRIVATE","sender_id":"u2","sender_name":"Binh","message_id":"m2","text":"Order 2 pho"}
{"timestamp":"2026-08-27T10:00:00Z","chat_id":"chat1","chat_type":"GROUP","sender_id":"u3","sender_name":"Chi","message_id":"m3","text":"Meeting at 3pm"}
{"timestamp":"2026-08-27T11:00:00Z","chat_id":"chat1","chat_type":"GROUP","sender_id":"u1","sender_name":"An","message_id":"m4","text":"Got it"}
{"timestamp":"2026-08-27T12:00:00Z","chat_id":"chat3","chat_type":"GROUP","sender_id":"u4","sender_name":"Dung","message_id":"m5","text":"Anyone for coffee?"}
EOF
}

teardown() {
  rm -rf "$TMPDIR"
}

@test "inspect-messages: shows all messages by default" {
  run ./inspect-messages.sh
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 5 ]
}

@test "inspect-messages: filters by --chat-id" {
  run ./inspect-messages.sh --chat-id chat1
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 3 ]

  # All results should be from chat1
  for line in "${lines[@]}"; do
    CHAT="$(printf '%s' "$line" | jq -r '.chat_id')"
    [ "$CHAT" = "chat1" ]
  done
}

@test "inspect-messages: limits output with --limit" {
  run ./inspect-messages.sh --limit 2
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
}

@test "inspect-messages: filters by --since" {
  run ./inspect-messages.sh --since "2026-08-27T09:30:00Z"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 3 ]
}

@test "inspect-messages: filters by --until" {
  run ./inspect-messages.sh --until "2026-08-27T09:30:00Z"
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
}

@test "inspect-messages: combines --chat-id and --limit" {
  run ./inspect-messages.sh --chat-id chat1 --limit 1
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 1 ]
  [ "$(printf '%s' "${lines[0]}" | jq -r '.chat_id')" = "chat1" ]
}

@test "inspect-messages: outputs valid JSON lines" {
  run ./inspect-messages.sh
  [ "$status" -eq 0 ]
  for line in "${lines[@]}"; do
    printf '%s' "$line" | jq '.' > /dev/null
  done
}

@test "inspect-messages: shows help with --help" {
  run ./inspect-messages.sh --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage"* ]]
}

@test "inspect-messages: shows help with -h" {
  run ./inspect-messages.sh -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage"* ]]
}

@test "inspect-messages: handles missing log file gracefully" {
  export MESSAGES_LOG="$TMPDIR/nonexistent.jsonl"
  run ./inspect-messages.sh
  [ "$status" -eq 0 ]
  [[ "$output" == *"No messages logged yet"* ]]
}

@test "inspect-messages: fails on unknown option" {
  run ./inspect-messages.sh --bogus
  [ "$status" -ne 0 ]
  [[ "$output" == *"Unknown option"* ]]
}
