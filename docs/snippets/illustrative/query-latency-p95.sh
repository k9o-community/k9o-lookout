# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# The 95th percentile of a metric over a window, as one value. Any project role.
curl -X POST "<gateway-url>/@<project-slug>/observability/query" \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{"signalType":"metrics","mode":"aggregate","aggregation":"p95","filter":{"name":"http.request.duration"},"window":{"from":"2026-01-01T00:00:00Z","to":"2026-01-01T01:00:00Z"}}'
