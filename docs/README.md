# Lookout

Lookout shows a project's own telemetry in the Console: a default dashboard, a logs explorer with severity and text filters, a metrics view. It reads the telemetry the project's collector already holds, so your logs, metrics and traces stay in the region your project is homed.

## Contents

1. [Quick start](#1-quick-start)
2. [What it does and does not do](#2-what-it-does-and-does-not-do)
3. [Requirements](#3-requirements)
4. [Install and configure](#4-install-and-configure)
5. [Troubleshooting](#5-troubleshooting)
6. [What it stores and where it sends data](#6-what-it-stores-and-where-it-sends-data)
7. [Limits](#7-limits)
8. [Environment variables for the examples](#8-environment-variables-for-the-examples)
9. [Where to go next](#9-where-to-go-next)

## 1. Quick start

1. Install Lookout in the project. It has no settings to fill in ([section 4](#4-install-and-configure)).
2. Get a token that may send telemetry to the project from your operator. The variables the examples read are in [section 8](#8-environment-variables-for-the-examples).
3. Send one log line, then open **Observability** in the Console and choose **Logs**.

The Platform SDK has no call for telemetry ingest or query, so the example is a curl call. It sends one error log line to the project's collector and answers `202` when it is accepted.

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

The line takes a few seconds to become readable. Filter **Logs** by the service you sent (`checkout` unless you set `SERVICE`). The [usage guide](usage-guide.md) has the other tasks, including reading the default dashboard and querying from code, and the calls are in the [API reference](api-reference.md#post-observabilityv1logs-metrics-and-traces). More files are in [snippets/](snippets/).

## 2. What it does and does not do

Lookout:

- Reads logs, metrics and traces from the project's telemetry streams, and shows them in the Console as a dashboard, a logs explorer, a metrics view and a trace waterfall.
- Shows a default dashboard of seven panels: request latency at the 50th, 95th and 99th percentile, request count for the last hour, log volume by level, error rate and recent errors.
- Filters logs by severity, service and text, and opens a trace from a log line that carries a trace id.
- Keeps saved queries, service level objectives and custom dashboards, shared with the project's analysts.
- Runs every read as the person who is signed in, with that person's project role.

Lookout does not:

- Collect or store telemetry. The project's collector receives it, and Lookout reads it.
- Send alerts. Alerts are set at `/@<project-slug>/configure/notifications` and delivered by the platform.
- Change or delete telemetry.
- Call any host outside your project's gateway.

## 3. Requirements

- A token that may send telemetry to the project, for the Quick start call.
- A project that receives telemetry. Calling a function in the project already produces logs, spans and metrics; your own services send more with the routes in the [API reference](api-reference.md#2-routes).
- To see summaries: any project role. To see raw log lines and trace rows: `PROJECT_ANALYST` or above. To create, change or delete a saved query, SLO or dashboard: `PROJECT_ANALYST` or above, and only the author or a project admin changes or deletes a row.
- The Console reads one route of the project's gateway, as the signed-in person:

| Route | Method | Role |
|---|---|---|
| `/@<project-slug>/observability/query` | POST | any project role for summaries; `PROJECT_ANALYST` for raw log lines and trace rows |

Your services send telemetry to `/@<project-slug>/observability/v1/logs`, `/metrics` and `/traces`. The full request, response and error of each route is in the [API reference](api-reference.md).

## 4. Install and configure

Lookout has no install settings. It declares no permission, no credential and no webhook secret. Every read uses the session of the person using the Console.

## 5. Troubleshooting

| You see | Cause | Fix |
|---|---|---|
| A panel shows an error with a `K9O_OBSERVABILITY_` code | The query was refused. The code names the reason. | Look the code up in the [API reference](api-reference.md#7-errors). |
| A panel is empty | No signal in the window, or a filter matches none. | Widen the time range and clear the filters. Check the project is receiving telemetry. |
| A line you just sent is not in Logs | The line takes a few seconds to become readable. | Refresh the page. Check the service filter matches the `service` you sent. |
| Raw log lines show a role error and summaries work | Your role is below `PROJECT_ANALYST`. | Ask a project admin for the analyst role. |
| An ingest call returns `429` | One install posted more than 60 times in a minute. | Wait the seconds in the `Retry-After` header, then send again. |

## 6. What it stores and where it sends data

**Telemetry**: Lookout stores none. Logs, metrics and traces are held in the project's own telemetry streams, and retention is set per stream and billed on usage.

**Request telemetry**: when a project's request telemetry switch is on, each request produces a span in the project's own streams, and the span holds the full source IP. A span carries no subject id, so erasing a subject does not reach it; retention removes it. The project's telemetry retention ceiling is 28 days unless a current stream retention attestation raises it.

**Service names**: a service that an extension sends is stored as `<slug>` or `<slug>.<name>`, so filter on that stored name. A service a member's token sends is stored as sent.

**Tables**: Lookout creates three tables for saved queries, service-level objectives and custom dashboards: `lk_slos`, `lk_saved_queries` and `lk_dashboards`. A row holds a name, a stored query or configuration, and the member who created it. No telemetry and no end-user data is written to them, and a stored query refuses an email address or an end-user id in a literal. The tables are readable and writable by `PROJECT_ANALYST` and above, through the project's tables route.

**Outbound**: none. Lookout calls only the project's gateway.

## 7. Limits

| Limit | Value |
|---|---|
| Aggregations | `count`, `sum`, `avg`, `min`, `max`, `rate`, `p50`, `p90`, `p95`, `p99` |
| Time buckets | 1 minute, 5 minutes, 15 minutes, 1 hour, 6 hours, 1 day |
| Group-by dimensions in one query | 1 to 3 |
| Groups returned for a grouped query | 100 by default, 1,000 at most |
| Name of a saved query, SLO or dashboard | 1 to 120 characters |
| A literal value in a stored query | 256 characters |
| Ingest calls from one extension install | 60 a minute on each gateway instance; over it, `429` with `Retry-After` |
| Live panel refresh | every 15 seconds |

## 8. Environment variables for the examples

| Variable | Meaning | Where to find it |
|---|---|---|
| `GATEWAY_URL` | The base URL of the project's gateway. | Your operator. |
| `PROJECT_SLUG` | The project's slug. | The Console address after `@`. |
| `K9O_TOKEN` | A token for the project with the role the call needs. | Your operator. |
| `SERVICE` | Optional. The name of the service the log line belongs to; `checkout` when unset. | You choose it. |

## 9. Where to go next

- [Usage guide](usage-guide.md): read the dashboard, find errors, follow a trace, send telemetry, query from code.
- [API reference](api-reference.md): every route, table, role and error.
