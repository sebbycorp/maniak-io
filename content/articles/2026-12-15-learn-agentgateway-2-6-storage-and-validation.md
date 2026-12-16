---
title: "agentgateway 2.6: Storage modes, validation and config_dump"
date: 2026-12-15T00:15:00Z
draft: false
description: "See where UI and agctl changes are saved, catch a bad config before the gateway starts, and read the config the gateway actually built."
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

Lesson 2.5 gave the gateway a local SQLite database. This last lesson of Part one covers three tools that save hours: storage modes, so you know where changes go; validation, so you catch mistakes before you start; and `config_dump`, so you can see what the gateway really built.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/Vf3xsyWu2h4" title="agentgateway 2.6: Storage modes, validation and config_dump" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/Vf3xsyWu2h4).

## Storage modes, validation, and config_dump

Storage mode answers the question from the UI tour: when you change something in the UI or with `agctl`, where does it go? In file mode, the default, changes are written straight into `config.yaml`. In hybrid mode, `config.yaml` is read but never touched, and changes made in the UI or with `agctl` are stored in the database and layered on top of the file. Hybrid needs `config.database`. In `readOnly` mode, nothing can be changed from the UI at all.

Back up `config.yaml` first. In file mode, start the gateway, then add one LLM model through the admin API with `agctl standalone apply`. It prints `llm.model/llama3.2:3b applied`, and a new `llm:` block appears at the bottom of `config.yaml`. Restore the backup.

After that, add `config.storage.mode: hybrid` and restart. The same apply prints `llm.model/llama3.2:3b created`. On agentgateway v1.8.1, `agctl standalone get all` prints KIND, NAME, ID, and SOURCE. The model row is `llm.model` `llama3.2:3b` with SOURCE `database`, and `config.yaml` is unchanged. The course uses file mode, so the YAML stays the single source of truth and every change shows up in git. Hybrid fits a team that manages models through the UI and should not edit the file on disk. Remove the `storage:` block and restart.

`agentgateway -f config.yaml --validate-only` checks a config without starting anything and prints `Configuration is valid!`. With the port set to the words "four thousand", it prints `Error: gateways.default.port: invalid type: string "four thousand", expected u16 at line 7 column 11`. That names the field, what it expected, and the exact line. Run `--validate-only` before every restart.

If `SESSION_KEY` is set but is not valid, the gateway will not start. It needs 64 hex characters, exactly what `openssl rand -hex 32` gives you. The error `invalid session persistence key SESSION_KEY` points to that cause.

`config_dump`, on the admin port at http://localhost:15000/config_dump, shows the config the gateway built from your file after filling in every default. Port 4000 appears as `"key": "bind/4000"`, next to our gateway, our route, and our backend. When something is not behaving the way your YAML says it should, compare your file to this page. The Raw Configuration page (Tools, in the UI) and the admin API show the file exactly as written, so anything in it is visible to anyone who can open the UI. Keep secrets out of the file.

That is Part one: install the binary, write a config by hand, route traffic, break it and read the error, tour the UI, add a database, and check your work. In Part two, `config.yaml` is pointed at your model and becomes an LLM gateway.

The docs pages this lesson follows: [Storage modes](https://agentgateway.dev/docs/standalone/latest/documentation/setup/storage/) and [agctl standalone](https://agentgateway.dev/docs/standalone/latest/reference/agctl/).

## Chapters

- 0:00 Intro
- 0:15 Three storage modes
- 1:16 Validate before you start
- 1:44 The session key, one more time
- 2:33 Part one recap

## Code

```sh
cp config.yaml config.backup.yaml          # backup first

# File mode (the default): start the gateway, then in a second tab
printf 'kind: llm.model\nvalue:\n  name: llama3.2:3b\n  provider: ollama\n' \
  | agctl standalone apply -f -
# llm.model/llama3.2:3b applied
# config.yaml now has a new llm: block at the bottom
cp config.backup.yaml config.yaml          # restore
```

```yaml
# hybrid mode: add to the config: section, then restart
config:
  storage:
    mode: hybrid      # needs config.database
  database:
    url: sqlite://./data/agw.db
```

```sh
# apply the same model again
# llm.model/llama3.2:3b created
agctl standalone get all
# KIND             NAME         ID           SOURCE
# traffic.gateway  default      default      file
# traffic.route    echo         echo         file
# llm.model        llama3.2:3b  llama3.2:3b  database
# config.yaml is unchanged; remove the storage: block and restart (the course uses file mode)

agentgateway -f config.yaml --validate-only
# Configuration is valid!
sed 's/port: 4000/port: "four thousand"/' config.yaml > broken.yaml
agentgateway -f broken.yaml --validate-only
# Error: gateways.default.port: invalid type: string "four thousand", expected u16 at line 7 column 11

openssl rand -hex 32                       # a valid 64-hex-character SESSION_KEY
# http://localhost:15000/config_dump       # the config the gateway built, defaults filled in
```

```yaml
# ~/agw-course/config.yaml (lab end): file mode, the course default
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

Check your work:

```sh
modules/02-install-and-first-run/02-06-storage-and-validation/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/02-install-and-first-run/02-06-storage-and-validation/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/02-install-and-first-run/02-06-storage-and-validation/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [2.5 The local database: the foundation for logs and cost](/articles/2026-12-15-learn-agentgateway-2-5-the-local-database/) · [video](https://youtu.be/g2V0LYi3-0g)
- Next: [3.1 LLM quickstart: your model through the gateway](/articles/2026-12-16-learn-agentgateway-3-1-llm-quickstart/)
- Lab: [02-06-storage-and-validation](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/02-install-and-first-run/02-06-storage-and-validation/lab)
- Storage modes: [Storage modes](https://agentgateway.dev/docs/standalone/latest/documentation/setup/storage/)
- agctl: [agctl standalone](https://agentgateway.dev/docs/standalone/latest/reference/agctl/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
