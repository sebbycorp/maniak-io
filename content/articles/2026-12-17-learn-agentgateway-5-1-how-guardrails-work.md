---
title: "agentgateway 5.1: How guardrails work"
date: 2026-12-17T00:32:00Z
draft: false
description: "How the gateway checks content on the way in and the way out: request and response guards, four actions, three kinds of guard, and a log of every decision."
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

Every client from the last module can now send anything to your model: a customer's email address, an API key pasted by mistake, a question you don't want your assistant to answer. Guardrails are how the gateway checks that content, on the way in and on the way out. There is no lab. The video is slides only.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/cF5UlwpS0MU" title="agentgateway 5.1: How guardrails work" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/cF5UlwpS0MU).

## How guardrails work

A guardrail is a check the gateway runs on the content of a request or an answer. It can block it, change it, or record it. This lesson is the map. The next four lessons configure each kind of guard.

Request guards run before anything reaches the model. They stop sensitive data from leaving your network. Response guards run on the model's answer before it reaches the client. They stop the model from leaking something back. Both are configured the same way, as lists of guards that run in order, and the first reject stops the chain.

When a guard matches, it can reject, mask, or audit. Reject blocks the request and returns an error, so the model never sees it. Mask replaces the match with a placeholder such as `<EMAIL_ADDRESS>` and the request carries on. Audit changes nothing and records that it matched. When nothing matches, the request passes. Mask is only for regex guards. Guards that call another service can reject or audit.

Regex guards are fast, local pattern matching. Built-in patterns cover email, phone, SSN, and credit card, and you can write your own. External services catch what a pattern can't, like harmful content: OpenAI moderation, AWS Bedrock Guardrails, Azure Content Safety, and Google Model Armor. A webhook is your own policy service. The gateway calls it, and it decides.

Under `llm.policies.guardrails` the guards apply to every model. Under a single model's `guardrails` they apply only to that model. If both are set, they combine: the shared ones run first, then the model's own. This course uses the shared section, so the same guardrails work on all three paths.

Every decision is recorded. Each request in the log carries a list of what each guard did (allow, mask, audit, or reject), under `agw.ai.guardrails`. Rejected requests are stored too, with the reason `error: request rejected by regex guardrail`. So you can always answer what the gateway blocked today, and why.

Two checkpoints, four actions, three kinds of guard, and a record of every decision. Next is 5.2, regex guards: credentials and personal data.

The docs page this lesson follows: [About guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/).

## Code

There is no lab. These are the configuration outlines from the slides.

Shared. This applies to every model, and it is the section this course uses:

```yaml
# Shared: applies to every model (used in this course)
llm:
  policies:
    guardrails:      # every model
      request: [...]
      response: [...]
```

One model only:

```yaml
# Per model: applies to this model only
llm:
  models:
  - name: course-chat
    guardrails:      # this model only
      request: [...]
```

Each request logs what the guards did:

```json
{
  "agw.ai.guardrails": [
    { "phase": "request", "guard": "regex", "action": "reject" }
  ]
}
```

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [4.4 Codex, OpenCode and other agents](/articles/2026-12-17-learn-agentgateway-4-4-codex-and-opencode/) · [video](https://youtu.be/7PkrDnV9ow0)
- Next: [5.2 Regex guards: credentials and personal data](/articles/2026-12-18-learn-agentgateway-5-2-regex-guards/)
- About guardrails: [About guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
