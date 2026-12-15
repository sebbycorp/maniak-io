---
title: "agentgateway 1.1: Why AI traffic needs its own gateway"
date: 2026-12-15T00:04:00Z
draft: false
description: "Why a direct call to a model stops working once a company has more than one app, and why a traditional API gateway cannot see cost, tools, or agent sessions."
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

In lesson 0.2 the terminal called a model directly, and it worked. This lesson is why that stops working once more than one team is doing it. There is no lab. The next lesson says what agentgateway does about it.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/S-WfiZ6jG0M" title="agentgateway 1.1: Why AI traffic needs its own gateway" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/S-WfiZ6jG0M).

## Apps times providers

Picture a company six months into using AI. Support has a chatbot on OpenAI. Engineering uses Claude for coding. Someone is testing a local model. Data science is trying Gemini.

That is four apps and four providers. Every app has its own key and its own integration. Add one provider and every app has to change. It grows as apps times providers.

What goes wrong in practice:

- Keys leak. They get pasted into config files, Slack, and notebooks. Once a key is in twenty places, you cannot rotate it.
- Nobody knows who spent what. The bill shows up at the end of the month as one number.
- There is no audit trail. If someone sends customer data to a model, you find out later, if you find out at all.
- Every team rebuilds retries, fallbacks, and timeouts. When a provider has an outage, every app goes down with it.

## Agents make it worse

An agent does not call a model once. It calls the model, then a tool, then the model again, then maybe another agent, in a loop, on its own.

Tools are reached through MCP. Agents talk to each other through A2A. Later modules cover both. One user request can turn into dozens of calls, and many of those calls can do real things: write files, send email, close tickets.

A traditional API gateway already sits in front of most HTTP APIs. It sees a route and a body. It does not know that this request is a chat completion for a specific model, that the response used a few thousand tokens, that another request is a tool call named `delete_repo`, or that twenty calls belong to one agent session.

To log cost, enforce a budget, or block a dangerous tool call, the gateway has to understand what is inside the traffic. That is the job of an AI gateway. [Lesson 1.2](/articles/2026-12-15-learn-agentgateway-1-2-what-agentgateway-solves/) is what agentgateway does with that.

The docs page this lesson follows: [Introduction](https://agentgateway.dev/docs/standalone/latest/documentation/about/introduction/).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [0.3 Course toolkit](/articles/2026-12-15-learn-agentgateway-0-3-course-toolkit/)
- Next: [1.2 What agentgateway solves](/articles/2026-12-15-learn-agentgateway-1-2-what-agentgateway-solves/)
