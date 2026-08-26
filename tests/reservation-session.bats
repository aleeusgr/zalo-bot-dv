#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  cp ./reservation-session.sh "$TEST_DIR/reservation-session.sh"
  cd "$TEST_DIR"
  export RESERVATION_STATE_DIR="$TEST_DIR/state"
  chmod +x reservation-session.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "saved reservation session can be loaded by sender key" {
  SESSION='{"date":"2026-08-26","time":null,"party_size":4,"name":"Alex"}'

  run ./reservation-session.sh save 38cb2a30146efd30a47f "$SESSION"
  [ "$status" -eq 0 ]

  run ./reservation-session.sh load 38cb2a30146efd30a47f
  [ "$status" -eq 0 ]
  [ "$(printf '%s' "$output" | jq -c .)" = "$(printf '%s' "$SESSION" | jq -c .)" ]
}
