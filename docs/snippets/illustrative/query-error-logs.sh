# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# The error lines of one service in a window. Needs the PROJECT_ANALYST role.
curl -X POST "<gateway-url>/@<project-slug>/observability/query" \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{"signalType":"logs","mode":"raw","filter":{"service":"<service>","level":"ERROR"},"window":{"from":"2026-01-01T00:00:00Z","to":"2026-01-01T01:00:00Z"},"limit":50}'
