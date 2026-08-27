#!/usr/bin/env bats

setup() {
  REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  CASES_FILE="$BATS_TEST_DIRNAME/reservation-smoke-cases.tsv"
  PARSER="$REPO_ROOT/reservation-parse.sh"

  export RESERVATION_TODAY="2026-08-25"
}

@test "reservation smoke cases" {
  [ -x "$PARSER" ]
  [ -f "$CASES_FILE" ]

  failures=0
  tested=0

  while IFS=$'\t' read -r case_status input expected; do
    # Ignore header.
    if [ "$case_status" = "status" ]; then
  continue
fi

case "$case_status" in
  passed|failed)
    echo "# skipping [$case_status]: $input"
    continue
    ;;
  "not tested")
    ;;
  *)
    echo "# invalid status '$case_status': $input"
    failures=$((failures + 1))
    continue
    ;;
esac

    tested=$((tested + 1))

    echo "# testing: $input"

    run env \
      RESERVATION_TODAY="$RESERVATION_TODAY" \
      "$PARSER" "$input"

    if [ "$status" -ne 0 ]; then
      echo "# FAILED: parser exited with status $status"
      echo "# output: $output"
      failures=$((failures + 1))
      continue
    fi

    actual="$(
      printf '%s' "$output" |
        jq -c '{
          intent,
          date,
          time,
          party_size,
          name,
          needs_clarification
        }'
    )"

    expected_normalized="$(
      printf '%s' "$expected" | jq -c .
    )"

    if [ "$actual" = "$expected_normalized" ]; then
      echo "# PASSED"
    else
      echo "# FAILED"
      echo "# expected: $expected_normalized"
      echo "# actual:   $actual"
      failures=$((failures + 1))
    fi
  done < "$CASES_FILE"

  echo "# newly tested: $tested"
  echo "# failures:     $failures"

  [ "$failures" -eq 0 ]
}
