# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# Send one log line to the project's collector. Needs a token that may send telemetry. Answers 202 when accepted.
curl -X POST "<gateway-url>/@<project-slug>/observability/v1/logs" \
  -H "Authorization: Bearer <token>" \
  -H "Content-Type: application/json" \
  -d '{"signals":[{"occurredAt":"2026-01-01T00:00:00Z","severity":"ERROR","body":"payment provider timed out","attributes":{"service":"<service>"}}]}'
