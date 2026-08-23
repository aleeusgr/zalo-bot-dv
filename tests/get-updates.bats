#!/usr/bin/env bats

setup() {
  TEST_DIR="$(mktemp -d)"
  export PATH="$TEST_DIR:$PATH"

  cp ./get-updates.sh "$TEST_DIR/get-updates.sh"
  cd "$TEST_DIR"

  printf '%s\n' 'BOT_TOKEN=test-token' > secrets

  cat > curl <<'EOF'
#!/usr/bin/env sh
printf '%s\n' "$@" > curl.args
printf '%s\n' \
  '{"ok":true,"result":{"message":{"text":"hi"}},"error_code":0}'
EOF

  chmod +x curl get-updates.sh
}

teardown() {
  rm -rf "$TEST_DIR"
}

@test "get-updates succeeds" {
  run ./get-updates.sh

  [ "$status" -eq 0 ]
}

@test "get-updates calls Zalo getUpdates endpoint with token" {
  run ./get-updates.sh

  grep -q \
    'https://bot-api.zaloplatforms.com/bottest-token/getUpdates' \
    curl.args
}

@test "get-updates sends timeout 30" {
  run ./get-updates.sh

  grep -q '"timeout": 30' curl.args
}

@test "get-updates returns curl response" {
  run ./get-updates.sh

  [ "$status" -eq 0 ]
  [[ "$output" == *'"ok":true'* ]]
}

@test "get-updates fails when secrets file is missing" {
  rm secrets

  run ./get-updates.sh

  [ "$status" -ne 0 ]
  [[ "$output" == *"secrets"* ]]
}

@test "get-updates fails when BOT_TOKEN is missing" {
  printf '%s\n' 'OTHER_SECRET=value' > secrets

  run ./get-updates.sh

  [ "$status" -ne 0 ]
  [[ "$output" == *"BOT_TOKEN"* ]]
}
