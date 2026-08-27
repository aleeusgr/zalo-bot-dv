#!/usr/bin/env bats

setup() {
  export TMPDIR="$(mktemp -d)"
  export MESSAGES_LOG="$TMPDIR/messages.jsonl"
}

teardown() {
  rm -rf "$TMPDIR"
}

@test "log-message: appends a JSON record to the log file" {
  run ./log-message.sh "chat1" "GROUP" "user1" "An" "msg1" "Hello world"
  [ "$status" -eq 0 ]
  [ -f "$MESSAGES_LOG" ]

  RECORD="$(cat "$MESSAGES_LOG")"
  [ "$(printf '%s' "$RECORD" | jq -r '.chat_id')" = "chat1" ]
  [ "$(printf '%s' "$RECORD" | jq -r '.chat_type')" = "GROUP" ]
  [ "$(printf '%s' "$RECORD" | jq -r '.sender_id')" = "user1" ]
  [ "$(printf '%s' "$RECORD" | jq -r '.sender_name')" = "An" ]
  [ "$(printf '%s' "$RECORD" | jq -r '.message_id')" = "msg1" ]
  [ "$(printf '%s' "$RECORD" | jq -r '.text')" = "Hello world" ]
}

@test "log-message: includes ISO 8601 UTC timestamp" {
  run ./log-message.sh "chat1" "PRIVATE" "user1" "An" "msg1" "test"
  [ "$status" -eq 0 ]

  TIMESTAMP="$(cat "$MESSAGES_LOG" | jq -r '.timestamp')"
  [[ "$TIMESTAMP" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]
}

@test "log-message: creates parent directory if it does not exist" {
  export MESSAGES_LOG="$TMPDIR/nested/deep/messages.jsonl"

  run ./log-message.sh "chat1" "GROUP" "user1" "An" "msg1" "test"
  [ "$status" -eq 0 ]
  [ -f "$MESSAGES_LOG" ]
}

@test "log-message: appends multiple records (one per call)" {
  ./log-message.sh "chat1" "GROUP" "user1" "An" "msg1" "first"
  ./log-message.sh "chat1" "GROUP" "user2" "Binh" "msg2" "second"

  [ "$(wc -l < "$MESSAGES_LOG")" -eq 2 ]
  [ "$(jq -r '.text' "$MESSAGES_LOG" | head -1)" = "first" ]
  [ "$(jq -r '.text' "$MESSAGES_LOG" | tail -1)" = "second" ]
}

@test "log-message: handles special characters in text" {
  run ./log-message.sh "chat1" "GROUP" "user1" "An" "msg1" 'Line 1\nLine 2 "quoted" $var'
  [ "$status" -eq 0 ]

  TEXT="$(jq -r '.text' "$MESSAGES_LOG")"
  [ "$TEXT" = 'Line 1\nLine 2 "quoted" $var' ]
}

@test "log-message: fails without required arguments" {
  run ./log-message.sh
  [ "$status" -ne 0 ]
}

@test "log-message: fails with missing arguments" {
  run ./log-message.sh "chat1" "GROUP" "user1"
  [ "$status" -ne 0 ]
}
