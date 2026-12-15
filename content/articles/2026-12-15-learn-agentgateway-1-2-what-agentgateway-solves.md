---
title: "agentgateway 1.2: What agentgateway solves"
date: 2026-12-15T00:05:00Z
draft: false
description: "What agentgateway does with LLM, MCP, A2A, and HTTP traffic, the two ways to run it, and how the rest of the course fills in that map."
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

Lesson 1.1 was the problem. This one is what [agentgateway](https://agentgateway.dev) does about it, and how the rest of the course is laid out around that. There is no config in this lesson. The next one is why the project is written in Rust.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/whdHDhrr9MM" title="agentgateway 1.2: What agentgateway solves" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/whdHDhrr9MM).

## One data plane, four kinds of traffic

agentgateway is one proxy. It handles four kinds of traffic:

- LLM traffic: apps calling models.
- MCP traffic: agents calling tools.
- A2A traffic: agents calling other agents.
- Plain HTTP, the API traffic you already have.

"Data plane" means the part that carries the traffic, as opposed to the part that configures it. All four go through one process, configured in one file.

The project is open source and part of the Linux Foundation. The course follows the docs on [agentgateway.dev](https://agentgateway.dev), and this lesson follows the [introduction](https://agentgateway.dev/docs/standalone/latest/documentation/about/introduction/). The labs are pinned to v1.8.1.

## The map, and the course

| Traffic | What you get | Where the course picks it up |
|---|---|---|
| LLM | One endpoint for OpenAI, Anthropic, Ollama, and others. Clients such as Claude Code or the OpenAI SDK point at the gateway. Guardrails for credentials and personal data. Routing, including failover. Logs, traces, prices, virtual keys, and budgets. | Modules 3 to 6 in this set. Observability and cost sit later on the outline. |
| MCP | Many tool servers behind one endpoint, and a decision about who can use which tool. | Later modules, not in this set of 40. |
| A2A | Routing between agents, and the user's identity carried from hop to hop. | Later modules, not in this set of 40. |

Every module from here on fills in one box of that map.

## Two ways to run it

On Kubernetes, with the Gateway API. Or standalone: one binary and one config file.

This course uses standalone through module 6. Nothing to set up beyond the binary: no cluster and no cloud account. Module 14 comes back to Kubernetes and runs the same gateway there. What you learn in the standalone lessons carries over.

The binary is the same in three places: on your laptop, next to your apps; on a VM, as a shared gateway for a team; or in a cluster, in front of everything.

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [1.1 Why AI traffic needs its own gateway](/articles/2026-12-15-learn-agentgateway-1-1-why-ai-traffic-needs-its-own-gateway/)
- Next: [1.3 Why it's built in Rust](/articles/2026-12-15-learn-agentgateway-1-3-why-its-built-in-rust/)
- Upstream: [agentgateway/agentgateway](https://github.com/agentgateway/agentgateway)
