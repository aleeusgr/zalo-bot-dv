#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"

  cp ./reservation-parse.sh "$TEST_DIR/reservation-parse.sh"
  cd "$TEST_DIR"

  export RESERVATION_TODAY="2026-08-25"

  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA'
#!/usr/bin/env sh
printf '%s\n' "$1" > ollama-prompt
printf '%s\n' '{"intent":"reservation","date":"2026-08-26","time":"19:30","party_size":4,"name":"Alex","needs_clarification":[]}'
EOF_OLLAMA

  chmod +x reservation-parse.sh ollama-generate-with-log.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "asks Ollama to extract a reservation as JSON" {
  run ./reservation-parse.sh "table tomorrow at 7:30pm for 4, Alex"

  [ "$status" -eq 0 ]
  [ "$(printf '%s' "$output" | jq -r '.intent')" = "reservation" ]
  [ "$(printf '%s' "$output" | jq -r '.date')" = "2026-08-26" ]
  [ "$(printf '%s' "$output" | jq -r '.time')" = "19:30" ]
  [ "$(printf '%s' "$output" | jq -r '.party_size')" = "4" ]
  [ "$(printf '%s' "$output" | jq -r '.name')" = "Alex" ]
}

@test "includes current date and customer message in parser prompt" {
  run ./reservation-parse.sh "tmrw 7:30 4pax alex"

  [ "$status" -eq 0 ]
  grep -q "Today's date is 2026-08-25" ollama-prompt
  grep -q "tmrw 7:30 4pax alex" ollama-prompt
}

@test "prompt tells model not to invent missing reservation fields" {
  run ./reservation-parse.sh "I'd like a table tomorrow"

  [ "$status" -eq 0 ]
  grep -q "Do not invent missing values" ollama-prompt
  grep -q "missing or ambiguous" ollama-prompt
}

@test "accepts incomplete reservation with clarification fields" {
  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA_INCOMPLETE'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"reservation","date":"2026-08-26","time":null,"party_size":null,"name":null,"needs_clarification":["time","party_size"]}'
EOF_OLLAMA_INCOMPLETE
  chmod +x ollama-generate-with-log.sh

  run ./reservation-parse.sh "I'd like a table tomorrow"

  [ "$status" -eq 0 ]
  [ "$(printf '%s' "$output" | jq -r '.time')" = "null" ]
  [ "$(printf '%s' "$output" | jq -r '.party_size')" = "null" ]
  [ "$(printf '%s' "$output" | jq -r '.needs_clarification | join(",")')" = "time,party_size" ]
}

@test "accepts unclear intent without guessing reservation details" {
  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA_UNCLEAR'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"unclear","date":"2026-08-26","time":null,"party_size":4,"name":null,"needs_clarification":["intent","time"]}'
EOF_OLLAMA_UNCLEAR
  chmod +x ollama-generate-with-log.sh

  run ./reservation-parse.sh "there will be four of us tomorrow"

  [ "$status" -eq 0 ]
  [ "$(printf '%s' "$output" | jq -r '.intent')" = "unclear" ]
}

@test "rejects non-JSON model output" {
  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA_BAD'
#!/usr/bin/env sh
printf '%s\n' 'Sure, I can help with that reservation.'
EOF_OLLAMA_BAD
  chmod +x ollama-generate-with-log.sh

  run ./reservation-parse.sh "table tomorrow"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Reservation parser returned invalid JSON."* ]]
}

@test "rejects JSON with wrong field types" {
  cat > ollama-generate-with-log.sh <<'EOF_OLLAMA_BAD_TYPES'
#!/usr/bin/env sh
printf '%s\n' '{"intent":"reservation","date":"2026-08-26","time":"19:30","party_size":"four","name":"Alex","needs_clarification":[]}'
EOF_OLLAMA_BAD_TYPES
  chmod +x ollama-generate-with-log.sh

  run ./reservation-parse.sh "table tomorrow at 7:30 for four"

  [ "$status" -ne 0 ]
  [[ "$output" == *"Reservation parser returned invalid JSON."* ]]
}

@test "requires exactly one customer message argument" {
  run ./reservation-parse.sh

  [ "$status" -eq 2 ]
  [[ "$output" == *"Usage:"* ]]
}
