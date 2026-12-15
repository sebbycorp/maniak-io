---
title: "agentgateway 1.3: Why it's built in Rust"
date: 2026-12-15T00:06:00Z
draft: false
description: "Why agentgateway is written in Rust: long-lived AI connections, no garbage collector, memory safety, and one static binary."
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

Lesson 1.2 was the map of what agentgateway does. This one is why the project is written in Rust. There is no lab. You will not write any Rust in the course.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/cd_Nv9CFF4E" title="agentgateway 1.3: Why it's built in Rust" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/cd_Nv9CFF4E).

## Why Rust

agentgateway is written in Rust. AI traffic is long-lived. An SSE token stream stays open while the model writes. An MCP session stays open. An A2A task can run for minutes or hours. A gateway holds thousands of those connections, and what matters is tail latency (p99).

A garbage-collected language pauses to reclaim memory. One pause stalls every stream on that process. Rust has no garbage collector, so latency stays flat under load.

The Rust compiler rules out memory bugs such as buffer overflows and use-after-free. That matters for the hop that holds every API key and sees every prompt.

[Tokio](https://tokio.rs) lets a handful of threads serve thousands of connections. agentgateway ships as one static binary, and it is purpose-built for stateful agent protocols such as MCP and A2A.

The docs page this lesson follows: [Architecture](https://agentgateway.dev/docs/standalone/latest/documentation/about/architecture/).

## Chapters

- 0:00 Intro
- 0:11 AI traffic is long-lived
- 0:47 No garbage collector
- 1:15 Memory safety
- 1:40 Tokio
- 2:12 One static binary
- 2:38 Built for agent protocols
- 2:58 Recap and what's next

## Code

There is no lab. The terminal in the video checks the binary you already have:

```sh
agentgateway --version
ls -lh $(which agentgateway)
```

`agentgateway --version` prints the build. `ls -lh` on the path from `which` shows that the install is one file, a single static binary.

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [1.2 What agentgateway solves](/articles/2026-12-15-learn-agentgateway-1-2-what-agentgateway-solves/) · [video](https://youtu.be/whdHDhrr9MM)
- Next: [1.4 Architecture tour](/articles/2026-12-15-learn-agentgateway-1-4-architecture-tour/)
- Architecture: [Architecture](https://agentgateway.dev/docs/standalone/latest/documentation/about/architecture/)
- Tokio: [tokio.rs](https://tokio.rs)
- Upstream: [agentgateway/agentgateway](https://github.com/agentgateway/agentgateway)
