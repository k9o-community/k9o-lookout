# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# Sends one error log line to the project's collector, with a token that may send telemetry. Answers 202.
# Set GATEWAY_URL (the project's gateway), PROJECT_SLUG (after @ in the Console address) and K9O_TOKEN.
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
curl -sS -X POST "${GATEWAY_URL:?}/@${PROJECT_SLUG:?}/observability/v1/logs" \
  -H "Authorization: Bearer ${K9O_TOKEN:?}" \
  -H "Content-Type: application/json" \
  -d @- <<JSON
{"signals":[{"occurred_at":"$NOW","severity":"ERROR","body":"payment provider timed out","attributes":{"service":"${SERVICE:-checkout}"}}]}
JSON
