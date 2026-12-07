# Lookout API reference

Every route, table, role and error that Lookout uses. For orientation, see the [README](README.md).

Lookout serves no route of its own and runs no function. The Console reads the project's gateway as the signed-in person, and your services send telemetry to the project's collector. Every route takes `Authorization: Bearer <token>`.

## Contents

1. [Functions](#1-functions)
2. [Routes](#2-routes)
3. [Tables](#3-tables)
4. [Schedules](#4-schedules)
5. [Settings](#5-settings)
6. [Events the extension writes](#6-events-the-extension-writes)
7. [Errors](#7-errors)

## 1. Functions

None. Lookout has no function, no runtime route and no background logic.

## 2. Routes

URL of every route: `<gateway-url>/@<project-slug><path>`.

### `POST /observability/v1/logs`, `/metrics` and `/traces`

Sends telemetry to the project's collector.

| | |
|---|---|
| Called by | your services |
| Needs | a token that may send telemetry to the project |
| Idempotent | no: each call adds the signals it carries |
| Limits | an extension install: 60 calls a minute on each gateway instance |

**Input**: a JSON body `{ "signals": [ ... ] }`. Each signal carries `occurred_at` (ISO 8601) and `attributes`; set `service` in `attributes` (a metric sets it in `dimensions`).

| Signal | Fields |
|---|---|
| Log | `severity` (`DEBUG`, `INFO`, `NOTICE`, `WARN`, `ERROR` or `FATAL`), `body` |
| Metric | `name`, `kind` (`counter`, `gauge` or `histogram`), `unit`, `value` |
| Span | `trace_id`, `span_id`, `parent_span_id` (null for the root), `name`, `started_at`, `ended_at`, `status` (`OK`, `ERROR` or `UNSET`) |

**Output**: `202` when the signals are accepted. An extension install over its limit gets `429` with code `K9O_RATE_LIMITED` and a `Retry-After` header holding the seconds left in the minute. A service an extension sends is stored as `<slug>` or `<slug>.<name>`.

**Example** (curl): `snippets/illustrative/send-logs.sh`

### `POST /observability/query`

Reads logs, metrics or traces.

| | |
|---|---|
| Called by | the Console, or your code |
| Needs | any project role for an aggregate; `PROJECT_ANALYST` for raw log lines and trace rows |
| Idempotent | yes |
| Limits | see the table below |

**Input**

| Field | Type | Notes |
|---|---|---|
| `signal_type` | string | `logs`, `metrics` or `traces`. |
| `mode` | string | `raw` returns rows; `aggregate` returns a roll-up. |
| `aggregation` | string | Needed for a plain aggregate: `count`, `sum`, `avg`, `min`, `max`, `rate`, `p50`, `p90`, `p95` or `p99`. |
| `filter` | object | Optional. `name` (the metric or span name), `service` (the `service` attribute of a log or span, or the `service` dimension of a metric) and `level` (log severity, upper case, matched exactly). |
| `window` | object | Optional. `from` and `to`, ISO 8601. |
| `bucket_seconds` | integer | Optional, aggregate only. Splits the result into time buckets: 60, 300, 900, 3600, 21600 or 86400. Omit it for one value over the whole window. |
| `limit` | integer | Optional, raw only. A cap on the rows returned. |
| `group_by` | array of string | Optional, with `values`. 1 to 3 dimensions: `severity`, `name`, `kind`, `unit`, `status`, `attr:<key>` or `dim:<key>`. |
| `values` | array | Optional, with `group_by`. Several aggregations in one pass. |
| `group_limit` | integer | Optional. Groups returned: 100 by default, 1,000 at most. |

**Output**: `{ "data": { "signal_type", "mode", "results", "truncated" }, "meta": {} }`. In raw mode each row of `results` carries the stored columns (a log line has `severity` and `body`). In aggregate mode each row is a value, or a bucket with a value. A grouped row has `group`, `bucket` when bucketed, and `values` keyed by aggregation. `truncated` is present and true when a cap cut the result.

**Errors**: `400` for a malformed body, `403` when the role is too low; both carry a code that starts with `K9O_OBSERVABILITY_`.

**Example** (curl): `snippets/illustrative/query-error-logs.sh`, `snippets/illustrative/query-latency-p95.sh`


## 3. Tables

Lookout creates three tables in the project's extension schema. They hold configuration only: no telemetry and no end-user data.

| Table | Columns |
|---|---|
| `lk_slos` | `id`, `name`, `objective_pct` (above 0, at most 100), `window_seconds` (above 0), `indicator` (the stored query), `created_by`, `created_at`, `updated_at` |
| `lk_saved_queries` | `id`, `name`, `query`, `created_by`, `created_at`, `updated_at` |
| `lk_dashboards` | `id`, `name`, `panels`, `layout`, `created_by`, `created_at`, `updated_at` |

The platform sets `id`, `created_by`, `created_at` and `updated_at` on every write. `name` is 1 to 120 characters. Each table is open to `PROJECT_ANALYST` and above through the project's tables route. Only the author or a project admin can change or delete a row. A stored query keeps no end user's data: a literal over 256 characters, an email address or an end-user id is refused.

## 4. Schedules

None.

## 5. Settings

None.

## 6. Events the extension writes

Lookout declares no audit event of its own. A write to one of its tables is recorded by the platform as `extension.table_row.created`, `extension.table_row.updated` or `extension.table_row.deleted`, with the table and the row id and never a column value. Reads are not recorded.

## 7. Errors

| Code or status | Meaning |
|---|---|
| `K9O_OBSERVABILITY_*` (400) | The query body was refused: the code names the field. |
| `K9O_OBSERVABILITY_*` (403) | Your role is below the one the signal needs. |
| `202` on ingest | Accepted. Any other status is a refusal and its body says why. |
| `K9O_RATE_LIMITED` (429) on ingest | One extension install posted more than 60 times in a minute. Retry after the `Retry-After` seconds; a retry after that succeeds. |
