# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# The error lines of one service in the last hour. Needs the PROJECT_ANALYST role.
# Set GATEWAY_URL (the project's gateway), PROJECT_SLUG (after @ in the Console address) and K9O_TOKEN.
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
FROM=$(date -u -v-1H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
curl -sS -X POST "${GATEWAY_URL:?}/@${PROJECT_SLUG:?}/observability/query" \
  -H "Authorization: Bearer ${K9O_TOKEN:?}" \
  -H "Content-Type: application/json" \
  -d @- <<JSON
{"signal_type":"logs","mode":"raw","filter":{"service":"${SERVICE:-checkout}","level":"ERROR"},"window":{"from":"$FROM","to":"$NOW"},"limit":50}
JSON
