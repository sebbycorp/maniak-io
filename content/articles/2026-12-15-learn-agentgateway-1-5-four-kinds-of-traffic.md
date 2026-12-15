---
title: "agentgateway 1.5: Four kinds of traffic"
date: 2026-12-15T00:08:00Z
draft: false
description: "What the gateway sees in HTTP, LLM, MCP, and A2A traffic, and why the course follows that order from simplest to most complex."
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

Lesson 1.4 was the architecture. This one is the four kinds of traffic agentgateway handles. The course follows them in order, from simplest to most complex. There is no lab. The video is slides only.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/4sqwGNWLv_s" title="agentgateway 1.5: Four kinds of traffic" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/4sqwGNWLv_s).

## Four kinds of traffic

HTTP. The gateway sees the method, the path, and the headers. It can route, retry, add authentication, and log. Module 2 starts here.

LLM, Part II. The gateway reads the request body, so it knows which model was asked for, and it reads the token counts in the response. It can route by model, translate between OpenAI-style and Anthropic-style APIs, block a prompt containing a password, and work out what each request cost.

MCP, Part III. The gateway sees which tool is called, with what arguments, and by whom. It can put many tool servers behind one address, hide tools, and block a dangerous call.

A2A, Part IV. The gateway sees which agent called which. It can make each hop carry the right identity, so the downstream agent knows which user it acts for.

By Part IV, one user request goes from agent to agent, then to tools, then to a model. Every hop is visible and controllable.

The docs pages this lesson follows: [LLM](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/), [MCP](https://agentgateway.dev/docs/standalone/latest/documentation/mcp/about/), and [A2A](https://agentgateway.dev/docs/standalone/latest/documentation/agent/about/).

## Chapters

- 0:00 Intro
- 0:10 HTTP
- 0:30 LLM
- 0:54 MCP
- 1:18 A2A
- 1:37 The course follows the traffic

## Code

There is no lab. These are the example requests from the slides.

HTTP:

```http
GET /weather?city=Oslo HTTP/1.1
Host: api.weather.example
Accept: application/json
```

LLM. The request, and the token counts in the response:

```text
POST /v1/chat/completions
```

```text
{ "model": "llama3.2:3b", "messages": [ ... ] }
```

```text
"usage": { "prompt_tokens": 12, "completion_tokens": 9 }
```

MCP. A JSON-RPC `tools/call` for `search_tickets`:

```text
tools/call
search_tickets
{ "query": "refund" }
```

A2A. A JSON-RPC `message/send`:

```text
message/send
Research this topic
```

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [1.4 Architecture tour](/articles/2026-12-15-learn-agentgateway-1-4-architecture-tour/) · [video](https://youtu.be/9RgMljHcRAA)
- Next: [2.1 Install the binary](/articles/2026-12-15-learn-agentgateway-2-1-install-the-binary/)
- LLM: [LLM](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/)
- MCP: [MCP](https://agentgateway.dev/docs/standalone/latest/documentation/mcp/about/)
- A2A: [A2A](https://agentgateway.dev/docs/standalone/latest/documentation/agent/about/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
