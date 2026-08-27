#!/usr/bin/env sh
set -eu

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <message>" >&2
  exit 2
fi

MESSAGE="$1"
TODAY="${RESERVATION_TODAY:-$(date +%F)}"

PROMPT="$(cat <<EOF_PROMPT
You extract table reservation information for Dong Vui, a food and beverage venue.

Today's date is $TODAY.

Return JSON only. Do not use Markdown or code fences.
Use exactly this shape:
{
  \"intent\": \"reservation\" | \"not_reservation\" | \"unclear\",
  \"date\": \"YYYY-MM-DD\" | null,
  \"time\": \"HH:MM\" | null,
  \"party_size\": integer | null,
  \"name\": string | null,
  \"needs_clarification\": [string]
}

Rules:
- Extract only information supported by the customer's message.
- Resolve relative dates such as today and tomorrow using today's date above.
- Do not invent missing values.
- If a reservation field is missing or ambiguous, use null and add its field name to needs_clarification.
- If the message is clearly not asking about a table reservation, set intent to not_reservation.
- If reservation intent itself is ambiguous, set intent to unclear.

Customer message:
$MESSAGE
EOF_PROMPT
)"

RAW="$(./ollama-generate-with-log.sh "$PROMPT")"

if ! printf '%s' "$RAW" | jq -e '
  type == "object" and
  (.intent == "reservation" or .intent == "not_reservation" or .intent == "unclear") and
  ((.date == null) or (.date | type == "string")) and
  ((.time == null) or (.time | type == "string")) and
  ((.party_size == null) or (.party_size | type == "number" and floor == .)) and
  ((.name == null) or (.name | type == "string")) and
  (.needs_clarification | type == "array") and
  ([.needs_clarification[] | type == "string"] | all)
' >/dev/null 2>&1; then
  echo "Reservation parser returned invalid JSON." >&2
  printf '%s\n' "$RAW" >&2
  exit 1
fi

printf '%s' "$RAW" | jq -c '{
  intent,
  date,
  time,
  party_size,
  name,
  needs_clarification
}'
