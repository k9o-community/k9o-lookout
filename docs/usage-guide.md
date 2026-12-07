# Lookout usage guide

Tasks, in the order you do them. The calls are in the [API reference](api-reference.md); the variables the examples read are in the [README](README.md#8-environment-variables-for-the-examples).

## Contents

1. [Read the default dashboard](#1-read-the-default-dashboard)
2. [Find the errors in your logs](#2-find-the-errors-in-your-logs)
3. [Follow a request through a trace](#3-follow-a-request-through-a-trace)
4. [Send telemetry from your service](#4-send-telemetry-from-your-service)
5. [Query logs and metrics from code](#5-query-logs-and-metrics-from-code)

## 1. Read the default dashboard

**Goal**: see whether the project is healthy in the last hour.

**Before you start**: the project receives telemetry; any project role.

1. Open **Observability** in the Console.
2. Read the top row: request latency at the 50th, 95th and 99th percentile, and the request count for the last hour.
3. Read the second row: log volume by level over six hours, one line per level, and the error rate. Choose a level in the legend to hide or show its line.
4. Read the last panel: recent errors.

**Check**: each panel shows a number, a chart or a table. A panel with no data in the window says so.

**When it goes wrong**: a panel shows an error code (README section 5).

**Next**: task 2 to look at the errors.

## 2. Find the errors in your logs

**Goal**: list the error lines of one service and read them.

**Before you start**: the `PROJECT_ANALYST` role.

1. Open **Logs**.
2. Set the severity filter to `ERROR`, and choose the service.
3. Type a word from the message into the text filter to narrow the list.
4. Choose a line to read it in full. A line that carries a trace id has a link to its trace.

**Check**: the list shows only lines of the severity and service you chose, newest first.

**When it goes wrong**: the list is empty (widen the time range; README section 5); the page shows a role error (your role is below `PROJECT_ANALYST`).

**Next**: task 3 to follow the request.

## 3. Follow a request through a trace

**Goal**: see where a slow or failed request spent its time.

**Before you start**: the `PROJECT_ANALYST` role; a log line or a trace id to start from.

1. Open the trace from a log line, or open **Traces** and choose one.
2. Read the waterfall. Each span shows its service, its start and duration, and its status.
3. Find the span with status `ERROR`, or the widest bar, under its parent.

**Check**: the spans form one tree under a single root.

**Next**: task 5 to ask the same question from code.

## 4. Send telemetry from your service

**Goal**: send a log line to the project's collector and see it in Lookout.

**Before you start**: a token that may send telemetry to the project; a name for the service.

1. Send `POST /observability/v1/logs` with one log signal, setting `service` in its attributes.
`snippets/illustrative/send-logs.sh`

Illustrative: shows the shape of the call. Replace the placeholders for your project.

```sh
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
```

2. Expect `202`.
3. Open **Logs** in the Console and filter to the service. The line appears.

**Check**: the status is `202` and the line shows under the service name you set.

**When it goes wrong**: any status other than `202` (the body says why; API reference section 7).

**Next**: send metrics and spans the same way, to `/observability/v1/metrics` and `/traces`.

## 5. Query logs and metrics from code

**Goal**: get the error lines of the last hour, or the 95th percentile of a metric, with one call.

**Before you start**: a token with the `PROJECT_ANALYST` role for raw lines; any project role is enough for an aggregate.

1. Send `POST /observability/query` with the signal, the mode and the filter.
`snippets/illustrative/query-error-logs.sh`

Illustrative: shows the shape of the call. Replace the placeholders for your project.

```sh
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
```

2. For a roll-up, set `mode` to `aggregate` and name the aggregation.

`snippets/illustrative/query-latency-p95.sh`

Illustrative: shows the shape of the call. Replace the placeholders for your project.

```sh
# Illustrative: shows the shape of the call. Replace the placeholders for your project.
# The 95th percentile of a metric over the last hour, as one value. Any project role.
# Set GATEWAY_URL (the project's gateway), PROJECT_SLUG (after @ in the Console address) and K9O_TOKEN.
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
FROM=$(date -u -v-1H +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%SZ)
curl -sS -X POST "${GATEWAY_URL:?}/@${PROJECT_SLUG:?}/observability/query" \
  -H "Authorization: Bearer ${K9O_TOKEN:?}" \
  -H "Content-Type: application/json" \
  -d @- <<JSON
{"signal_type":"metrics","mode":"aggregate","aggregation":"p95","filter":{"name":"http.request.duration"},"window":{"from":"$FROM","to":"$NOW"}}
JSON
```

**Check**: the response has `data.results`. An aggregate over the whole window has one row.

**When it goes wrong**: `400` with a `K9O_OBSERVABILITY_` code (the body names the field); `403` (the role is too low for raw rows).
