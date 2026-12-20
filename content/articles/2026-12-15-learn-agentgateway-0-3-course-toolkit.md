---
title: "agentgateway 0.3: Course toolkit"
date: 2026-12-15T00:03:00Z
draft: false
description: "Install the learn agentgateway toolkit, create a gitignored .env, and turn on schema checks for config.yaml."
categories:
  - AI
  - Infrastructure
tags:
  - agentgateway
  - Learn agentgateway
  - LLM Gateway
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

This lesson gets the toolkit out of the way. You download the course labs, create a `.env` that git will not commit, and point your editor at the agentgateway config schema so typos show up before you run anything.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/hy4yvLCN_FM" title="agentgateway 0.3: Course toolkit" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/hy4yvLCN_FM).

## What you install

| Tool | Why it is here |
|---|---|
| `git` | Initialize the lab folder so the check scripts can find the repo root |
| `curl` and `jq` | Send requests and read the JSON that comes back |
| Python 3 | A few small helper scripts |
| Node.js | A lot of MCP servers are started with `npx` |
| An editor | VS Code, or whatever you already use |
| Docker | Optional until the observability lessons, for Grafana and Keycloak |

`jq` pretty-prints and filters JSON. `npx` comes with Node.js. It downloads a package and runs it in one step.

## Code

Download the labs published on this site, then make that folder its own git root:

```sh
curl -L https://github.com/sebbycorp/maniak-io/archive/refs/heads/main.tar.gz | tar -xz
mv maniak-io-main/static/labs/learn-agentgateway learn-agentgateway
rm -rf maniak-io-main
cd learn-agentgateway
git init
```

The labs, configs, and helper scripts are under [/labs/learn-agentgateway/](/labs/learn-agentgateway/README.md). Keep the directory layout. The check scripts find `tools/lib.sh` from the git root of this folder, so `git init` is required after the download.

[tools/setup.sh](/labs/learn-agentgateway/tools/setup.sh) is the same setup in one script. It installs the agentgateway binary pinned in [versions.env](/labs/learn-agentgateway/versions.env) (`v1.8.1`), creates `.env`, adds a session key, pulls the Ollama models when you are on path A, and runs `tools/doctor.sh`. `tools/setup.sh --user` installs the binary under `~/.local/bin` instead of `/usr/local/bin`.

By hand, the file you actually create is `.env`. Start from [env.example](/labs/learn-agentgateway/env.example) (the same text as `.env.example`):

```sh
cp .env.example .env
echo "SESSION_KEY=$(openssl rand -hex 32)" >> .env
git status
```

`git status` should not list `.env`. Set `COURSE_PROVIDER` to the path you picked in lesson 0.2: `ollama`, `openai`, or `anthropic`. Keys for paths B and C go in this file and nowhere else.

```bash
# .env
COURSE_PROVIDER=ollama
COURSE_MODEL=llama3.2:3b
COURSE_MODEL_SMALL=llama3.2:1b

# Only for paths B and C. Leave empty on path A.
OPENAI_API_KEY=
ANTHROPIC_API_KEY=

# openssl rand -hex 32
SESSION_KEY=
```

`SESSION_KEY` is a random secret agentgateway uses for MCP session IDs. Module 2 covers it. If you leave it unset, agentgateway generates one and writes it into `config.yaml`. Setting it here keeps that value out of the config you will commit and show on screen.

Every config in the course starts with a schema line. With the [Red Hat YAML extension](https://marketplace.visualstudio.com/items?itemName=redhat.vscode-yaml), VS Code completes fields and marks typos before you run the gateway. The course copy of that editor setting is [.vscode/settings.json](/labs/learn-agentgateway/.vscode/settings.json).

```yaml
# yaml-language-server: $schema=https://agentgateway.dev/schema/config
gateways:
  default:
    port: 4000
```

Check the toolkit with [tools/doctor.sh](/labs/learn-agentgateway/tools/doctor.sh). The lesson lab notes are [here](/labs/learn-agentgateway/modules/00-before-you-start/00-03-toolkit/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [0.2 Choose your model path](/articles/2026-12-15-learn-agentgateway-0-2-choose-your-model-path/)
- Next: [1.1 Why AI traffic needs its own gateway](/articles/2026-12-15-learn-agentgateway-1-1-why-ai-traffic-needs-its-own-gateway/)
