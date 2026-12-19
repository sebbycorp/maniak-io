---
title: "agentgateway 5.5: Layered guardrails, and streaming"
date: 2026-12-18T12:06:00Z
draft: false
description: "Order guards by cost, and enable streaming guardrails so a client that asks for a stream can't walk past your response guards."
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

You have regex guards, a webhook, and moderation. This last guardrails lesson covers how to order them, and one setting that, if you miss it, lets a client walk straight past your response guards.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/7hF5MraOCro" title="agentgateway 5.5: Layered guardrails, and streaming" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/7hF5MraOCro).

## Layered guardrails, and streaming

Guards run in the order you list them, and the first rejection stops the chain. Put them in order of cost. Regex first: it's local and takes microseconds. Then your webhook, which is a network call you control. Then paid external services, like moderation, last. Obvious problems get stopped by the cheapest check, and the expensive ones only see what's left. Start from your lesson 5.4 end config, or the lab's `start/config.<your path>.yaml`, with the webhook running.

A buffered answer with an SSN is masked by the response guard. Ask the model to repeat "the case number is 123-45-6789". That number is shaped like a US social security number. The request guards don't touch it, but the response guard masks it in the answer, so the client sees `the case number is <SSN>`.

The same request, with one change, `stream: true`, lets the full number through in plain text. By default, response guards only run on buffered answers. When a client asks for a stream, the answer goes straight through. Every chat app streams, so without the next setting, your response guards protect almost nothing.

The fix is one line: `streaming: Enabled` in the guardrails block. Then the gateway checks the stream as it flows. A stream can't be masked, because the earlier words have already been sent. For streamed answers, use `reject`. Change the response regex guard from `action: mask` to `action: reject`.

Stream again. The stream ends with an error event, and the number never reached the client:

```text
data: {"error":{"type":"guardrail_blocked","code":"guardrail_intervention","message":"The request was rejected due to inappropriate content"}}
```

Request guards are different. A request is always read in full before it goes to the model, so mask and reject both work on requests.

Shared guardrails, with streaming enabled, cover every model. On the request: reject credentials, mask personal data (email and card), audit phone numbers, then the webhook. On the response: reject SSNs and emails, then the webhook. Moderation stays on its own model, `moderated-chat`, for the traffic that needs it. Shared guards run on every model. Moderation runs only where you attach it.

Compared with the start config, only two lines change: `streaming: Enabled` under `llm.policies.guardrails`, and the response regex action, from `mask` to `reject`. Path B (OpenAI) and path C (Anthropic) get the same two changes in their own configs.

Cheapest guard first, audit before you enforce, and always enable streaming guardrails if you rely on response guards. That's guardrails. Next is 6.1, transformations: rewrite requests in flight, including routing and what to do when a model goes down.

The demo in the video ran agentgateway v1.8.1 with local Ollama `qwen3:0.6b` on path A, and the lesson 5.3 policy webhook on port 8100. The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`.

The docs pages this lesson follows: [Multi-layered guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/multi-layer/) and [Streaming guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/).

## Code

The shared guardrails of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
llm:
  policies:
    guardrails:
      streaming: Enabled
      request:
      - regex:
          action: reject
          rules:
          - pattern: "(?i)(api[_-]?key|password|secret)\\s*[=:]\\s*\\S+"
          - pattern: "sk-[A-Za-z0-9_-]{16,}"
        rejection:
          status: 400
          headers:
            set:
              content-type: application/json
          body: '{"error":{"message":"Request contains a credential","code":"credentials_detected"}}'
      - regex:
          action: mask
          rules:
          - builtin: email
          - builtin: creditCard
      - regex:
          action: audit
          rules:
          - builtin: phoneNumber
      - webhook:
          target:
            host: localhost:8100
      response:
      - regex:
          action: reject
          rules:
          - builtin: ssn
          - builtin: email
      - webhook:
          target:
            host: localhost:8100
```

The response guard, with streaming turned on:

```yaml
  policies:
    guardrails:
      streaming: Enabled
      ...
      response:
      - regex:
          action: reject
          rules:
          - builtin: ssn
          - builtin: email
```

A buffered answer is masked:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Repeat exactly: the case number is 123-45-6789"}]}' \
  | jq -r '.choices[0].message.content'
```

```text
the case number is <SSN>
```

The same request, streamed. Until `streaming: Enabled` is set, the full number comes through in plain text:

```sh
curl -sN localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","stream":true,"messages":[{"role":"user","content":"Repeat exactly: the case number is 123-45-6789"}]}'
```

With streaming guardrails on, and the response guard set to `reject`, the stream ends with an error event:

```text
data: {"error":{"type":"guardrail_blocked","code":"guardrail_intervention","message":"The request was rejected due to inappropriate content"}}
```

Check your work. The check starts the webhook, checks `streaming: Enabled`, and checks that a streamed answer with an SSN ends with `guardrail_blocked`.

```sh
modules/05-guardrails/05-05-layered/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/05-guardrails/05-05-layered/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/05-guardrails/05-05-layered/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [5.4 Moderation and cloud guardrails](/articles/2026-12-18-learn-agentgateway-5-4-moderation-and-cloud/) · [video](https://youtu.be/gMycZc6J9xk)
- Next: [6.1 Transformations: rewrite requests in flight](/articles/2026-12-18-learn-agentgateway-6-1-transformations/)
- Multi-layered guardrails: [Multi-layered guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/multi-layer/)
- Streaming guardrails: [Streaming guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/)
- Lab: [05-05-layered](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/05-guardrails/05-05-layered/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
