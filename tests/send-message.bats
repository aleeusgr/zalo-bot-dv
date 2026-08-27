#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  cp ./send-message.sh "$TEST_DIR/send-message.sh"
  cd "$TEST_DIR"

  printf '%s\n' 'BOT_TOKEN=test-token' > secrets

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

printf '%s\n' '{"ok":true}'
EOF

  chmod +x curl send-message.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "send-message succeeds" {
  run ./send-message.sh "chat-123" "Hello"

  [ "$status" -eq 0 ]
}

@test "send-message calls correct endpoint" {
  run ./send-message.sh "chat-123" "Hello"

  grep -q \
    'https://bot-api.zaloplatforms.com/bottest-token/sendMessage' \
    curl.args
}

@test "send-message sends requested chat id" {
  run ./send-message.sh "chat-123" "Hello"

  run jq -r '.chat_id' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "chat-123" ]
}

@test "send-message sends requested text" {
  run ./send-message.sh "chat-123" "Hello world"

  run jq -r '.text' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = "Hello world" ]
}

@test "send-message preserves quotes in message text" {
  run ./send-message.sh "chat-123" 'Hello "Alex"'

  run jq -r '.text' curl.body

  [ "$status" -eq 0 ]
  [ "$output" = 'Hello "Alex"' ]
}

@test "send-message fails when secrets file is missing" {
  rm secrets

  run ./send-message.sh "chat-123" "Hello"

  [ "$status" -ne 0 ]
  [[ "$output" == *"secrets"* ]]
}

@test "send-message fails when BOT_TOKEN is missing" {
  printf '%s\n' 'OTHER_SECRET=value' > secrets

  run ./send-message.sh "chat-123" "Hello"

  [ "$status" -ne 0 ]
  [[ "$output" == *"BOT_TOKEN"* ]]
}
