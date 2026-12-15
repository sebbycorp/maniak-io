---
title: "agentgateway 1.4: Architecture tour"
date: 2026-12-15T00:07:00Z
draft: false
description: "How agentgateway is laid out before you install it: clients, one process, backends, config.yaml, the admin port, and what reloads without a restart."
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

Lesson 1.3 was why the project is written in Rust. This one is the architecture, before you install anything. There is no lab. The video is slides only.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/9RgMljHcRAA" title="agentgateway 1.4: Architecture tour" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/9RgMljHcRAA).

## The picture

Clients on the left. One agentgateway process in the middle. Backends on the right: models, tool servers, agents, and APIs.

The gateway reads one file, `config.yaml`. That file is the source of truth.

Four building blocks:

- Gateways are the ports the proxy listens on, usually 4000.
- Routes decide which requests go where.
- Backends are where the traffic ends up.
- Policies run along the way: authentication, rate limits, guardrails, and retries.

The `llm:`, `mcp:`, and `ui:` shortcuts attach to the gateway called `default`.

The admin interface on `localhost:15000` serves the admin API, a copy of the web UI, and the config dump for debugging.

The database is optional. It records request logs, token counts, costs, and budget usage.

Routes, models, and policies reload live when you save the file. The top-level `config:` section is only read at startup, so a change there needs a restart.

A client talks to the gateway on port 4000, policies run, and the request goes to a backend. Admin is on port 15000. The database sits on the side.

The docs pages this lesson follows: [Architecture](https://agentgateway.dev/docs/standalone/latest/documentation/about/architecture/) and [Database](https://agentgateway.dev/docs/standalone/latest/documentation/setup/database/).

## Chapters

- 0:00 Intro
- 0:10 The big picture
- 0:30 Config building blocks
- 0:55 The shortcuts
- 1:13 The admin plane
- 1:37 The database
- 2:04 What reloads and what doesn't
- 2:23 Recap and what's next

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [1.3 Why it's built in Rust](/articles/2026-12-15-learn-agentgateway-1-3-why-its-built-in-rust/) · [video](https://youtu.be/cd_Nv9CFF4E)
- Next: [1.5 Four kinds of traffic](/articles/2026-12-15-learn-agentgateway-1-5-four-kinds-of-traffic/)
- Architecture: [Architecture](https://agentgateway.dev/docs/standalone/latest/documentation/about/architecture/)
- Database: [Database](https://agentgateway.dev/docs/standalone/latest/documentation/setup/database/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
