---
title: "agentgateway 2.3: Your first config.yaml"
date: 2026-12-15T00:11:00Z
draft: false
description: "Write a config.yaml with one gateway on port 4000 and one route to an echo backend, then break the backend port and watch a live reload return 503."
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

Lesson 2.2 started agentgateway with no config. This one writes our own config.yaml. We start with plain HTTP, before any AI, because it is the easiest way to watch the gateway do its job.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/Y4jYfmUpJbc" title="agentgateway 2.3: Your first config.yaml" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/Y4jYfmUpJbc).

## Write config.yaml

The setup is curl on the left, the gateway on port 4000 in the middle, and a tiny echo backend on port 8000. The backend echoes back whatever request it receives.

The config has a schema line, so the editor catches typos like `prot: 4000` with a red squiggle. One gateway, called default, listens on port 4000. One route, named echo, has no matching rules, so it matches everything, and sends traffic to `127.0.0.1:8000`.

Run it with `agentgateway -f config.yaml`. There is no "generated a session key" line, because `SESSION_KEY` is set in the environment.

`curl -s localhost:4000/get` returns JSON from the backend through the gateway. The gateway log prints one line per request: the matched route, the backend, the status (200), and the duration.

Then we break it on purpose. Change the backend port to 8999 and save. Do not restart. Routes reload live. The curl now returns 503 Service Unavailable. The log says `upstream call failed: Connect: Connection refused`, with reason `UpstreamFailure` on route echo.

Set the port back to 8000 and the request returns 200 again.

A gateway on a port, a route, a backend. That is the core shape of every config in the course. LLMs, tools, agents, and policies plug into it.

The docs page this lesson follows: [HTTP quickstart](https://agentgateway.dev/docs/standalone/latest/documentation/quickstart/non-agentic-http/).

## Chapters

- 0:00 Intro
- 0:10 What we're building
- 0:27 Write config.yaml
- 0:52 Run it and send a request
- 1:20 What happens when the backend is down
- 1:47 Recap and what's next

## Code

```sh
# second terminal tab: the echo backend
python3 ~/learn-agentgateway/tools/echo.py
```

```yaml
# ~/agw-course/config.yaml
# yaml-language-server: $schema=https://agentgateway.dev/schema/config
gateways:
  default:
    port: 4000
routes:
- name: echo
  backends:
  - host: 127.0.0.1:8000
```

```sh
agentgateway -f config.yaml
curl -s localhost:4000/get
# break it: change the backend to 127.0.0.1:8999 and save, then
curl -s -w '\nstatus=%{http_code}\n' localhost:4000/get   # status=503
```

Check your work:

```sh
modules/02-install-and-first-run/02-03-first-config/lab/verify.sh
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/02-install-and-first-run/02-03-first-config/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/02-install-and-first-run/02-03-first-config/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [2.2 Zero-config start](/articles/2026-12-15-learn-agentgateway-2-2-zero-config-start/) · [video](https://youtu.be/V7Q7lUXJuIs)
- Next: [2.4 The UI tour](/articles/2026-12-15-learn-agentgateway-2-4-the-ui-tour/)
- Lab: [02-03-first-config](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/02-install-and-first-run/02-03-first-config/lab)
- HTTP quickstart: [HTTP quickstart](https://agentgateway.dev/docs/standalone/latest/documentation/quickstart/non-agentic-http/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
