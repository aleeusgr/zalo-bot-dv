#!/usr/bin/env sh
set -eu

usage() {
  printf 'Usage: %s load <session-key> | save <session-key> <json>\n' "$0" >&2
}

session_path() {
  KEY="$1"

  case "$KEY" in
    ''|*[!A-Za-z0-9._-]*)
      echo "Invalid reservation session key." >&2
      return 2
      ;;
  esac

  printf '%s/%s.json\n' "${RESERVATION_STATE_DIR:-./reservation-state}" "$KEY"
}

case "${1-}" in
  load)
    [ "$#" -eq 2 ] || { usage; exit 2; }
    PATHNAME="$(session_path "$2")" || exit $?
    [ -f "$PATHNAME" ] || exit 1
    cat "$PATHNAME"
    ;;
  save)
    [ "$#" -eq 3 ] || { usage; exit 2; }
    PATHNAME="$(session_path "$2")" || exit $?

    if ! printf '%s' "$3" | jq -e 'type == "object"' >/dev/null 2>&1; then
      echo "Reservation session must be a JSON object." >&2
      exit 2
    fi

    STATE_DIR="${RESERVATION_STATE_DIR:-./reservation-state}"
    mkdir -p "$STATE_DIR"
    TMP="$PATHNAME.tmp.$$"
    trap 'rm -f "$TMP"' EXIT HUP INT TERM
    printf '%s' "$3" | jq -c . > "$TMP"
    mv "$TMP" "$PATHNAME"
    trap - EXIT HUP INT TERM
    ;;
  *)
    usage
    exit 2
    ;;
esac
