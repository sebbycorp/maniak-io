---
title: "agentgateway 0.1: Trailer (what we're building)"
date: 2026-12-15T00:01:00Z
draft: false
description: "What the learn agentgateway course builds: one gateway in front of LLM, MCP, and agent-to-agent calls, on your own laptop."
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

Every useful thing an agent does is a call. A model, a tool, sometimes another agent. Most of those calls go straight from the app to the provider. Nothing in the middle can see who called what, what it cost, or whether the call should have been allowed.

This course puts [agentgateway](https://agentgateway.dev) in the middle. By the end you build one and lock it down, on your own laptop. This video is the map. There is no lab and no config yet.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/-AKMiMi-aX8" title="agentgateway 0.1: Trailer (what we're building)" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/-AKMiMi-aX8).

## Where this goes

Apps and agents on one side. On the other, LLMs (a local Llama model, OpenAI, or Anthropic), MCP tool servers, and other agents. One gateway between them, so every call can be logged, priced, routed, and checked against your rules.

```text
apps and agents
        |
        v
  agentgateway
        |
        +-- LLMs (Ollama, OpenAI, Anthropic)
        +-- MCP tool servers
        +-- other agents
```

The trailer splits the journey into five parts:

1. Getting started. Install the binary, write a config, look at the UI.
2. The LLM gateway. Providers, clients, guardrails, routing, observability, and cost.
3. MCP, which is how agents use tools, and how you secure those tools.
4. Agent-to-agent traffic, and carrying a user's identity across hops.
5. A capstone, where you build the whole thing from a blank file.

The lessons written down today are modules 0 through 6, plus module 14 on Kubernetes. That is 40 lessons. The index is [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/).

## What you need

A laptop. macOS or Linux, or Windows through WSL2. If it has 8 GB of RAM or more, you can run a small Llama model locally and pay nothing. If it does not, an OpenAI or Anthropic key works, and on the small models the course costs a few cents.

A lesson is a few slides and a demo. Most of them then have a lab you run yourself, and a check script that says whether it worked. The first lab is lesson 0.2, where you pick the model.

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Next: [0.2 Choose your model path](/articles/2026-12-15-learn-agentgateway-0-2-choose-your-model-path/)
- Project: [agentgateway](https://agentgateway.dev)
