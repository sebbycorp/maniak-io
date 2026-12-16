---
title: "agentgateway 2.5: The local database: the foundation for logs and cost"
date: 2026-12-15T00:14:00Z
draft: false
description: "Add two lines of YAML so agentgateway keeps a local SQLite database, the foundation for request logs, analytics, and the cost dashboard."
categories:
  - AI
  - Infrastructure
tags:
  - agentgateway
  - Learn agentgateway
  - LLM Gateway
  - MCP
  - A2A
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

Lesson 2.4 served the UI on port 4000. Two lines of YAML give agentgateway a local database, the foundation for request logs, analytics, and the cost dashboard for the rest of the course.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/g2V0LYi3-0g" title="agentgateway 2.5: The local database: the foundation for logs and cost" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/g2V0LYi3-0g).

## Add a local database

Before the change, `agctl standalone logs` fails. There is nowhere to store logs. On agentgateway v1.8.1 the error is `request log storage is not running (disabled, or no database configured)`.

The config file and the database do different jobs. The config file says how the gateway should behave, and you write it. The database holds what the gateway collects while it runs, and the gateway writes it. LLM logs and analytics (the cost dashboard), the hybrid storage mode, and API key budgets all need the database.

SQLite is a single file on disk with no server to run. It fits one gateway on a laptop. Postgres is for several gateway instances, or when the data should outlive the machine. Two gateways must never share one SQLite file.

Add this under the schema line in `config.yaml`:

```yaml
config:
  database:
    url: sqlite://./data/agw.db
```

`./` is relative to the folder you start agentgateway from. The `config:` section is only read at startup, so create the folder and restart. The log shows `initializing request log database schema` and `request log database schema is ready`.

`ls data` shows `agw.db`, plus `agw.db-shm` and `agw.db-wal`. `sqlite3 data/agw.db '.tables'` lists `_agentgateway_request_log_migrations`, `request_logs`, `request_log_payloads`, and `budget_usage`. `request_logs` is one row per LLM request. `request_log_payloads` holds full prompts, when that is enabled. `budget_usage` holds spend limits. Columns cover start and end time, duration, status, provider, the requested model and the answered model, input, output, and total tokens, cost, user and group, and time to first token.

`agctl standalone logs` now returns an empty table. The columns are time, status, duration, provider, model, tokens in and out, cost, and id. Rows show up once LLM traffic starts. The UI page LLM → Logs reads the same data.

Two safety notes. The file can hold prompts and the gateway's session key, so treat it as sensitive. The course `.gitignore` excludes `*.db`. Back it up like data, not like config, because logs cannot be rebuilt from git.

The docs pages this lesson follows: [Database](https://agentgateway.dev/docs/standalone/latest/documentation/setup/database/) and [Store logs in a database](https://agentgateway.dev/docs/standalone/latest/documentation/observability/access-logs/database/).

## Chapters

- 0:00 Intro
- 0:22 Config file versus database
- 0:48 SQLite or Postgres
- 2:24 Two safety notes
- 2:46 Recap and what's next

## Code

```yaml
# ~/agw-course/config.yaml (lab end): add under the schema line
config:
  database:
    url: sqlite://./data/agw.db
```

```yaml
# ~/agw-course/config.yaml (lab end)
# yaml-language-server: $schema=https://agentgateway.dev/schema/config
config:
  database:
    url: sqlite://./data/agw.db
gateways:
  default:
    port: 4000
ui:
  gateways: default
routes:
- name: echo
  backends:
  - host: 127.0.0.1:8000
```

```sh
agctl standalone logs
# before: Error: ... request log storage is not running (disabled, or no database configured)
mkdir -p data
agentgateway -f config.yaml
# restart; log: initializing request log database schema / request log database schema is ready
ls data
# agw.db  agw.db-shm  agw.db-wal
sqlite3 data/agw.db '.tables'
# _agentgateway_request_log_migrations  request_log_payloads  budget_usage  request_logs
sqlite3 data/agw.db 'pragma table_info(request_logs)' | cut -d'|' -f2
agctl standalone logs
# after: empty table  TIME STATUS DURATION PROVIDER MODEL TOKENS(IN/OUT) COST ID
```

Check your work:

```sh
modules/02-install-and-first-run/02-05-local-database/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/02-install-and-first-run/02-05-local-database/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/02-install-and-first-run/02-05-local-database/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [2.4 The UI tour](/articles/2026-12-15-learn-agentgateway-2-4-the-ui-tour/) · [video](https://youtu.be/8VKIuLNZEmU)
- Next: [2.6 Storage modes, validation and config_dump](/articles/2026-12-15-learn-agentgateway-2-6-storage-and-validation/)
- Lab: [02-05-local-database](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/02-install-and-first-run/02-05-local-database/lab)
- Database: [Database](https://agentgateway.dev/docs/standalone/latest/documentation/setup/database/)
- Store logs: [Store logs in a database](https://agentgateway.dev/docs/standalone/latest/documentation/observability/access-logs/database/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
