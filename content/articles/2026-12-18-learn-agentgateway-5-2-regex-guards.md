---
title: "agentgateway 5.2: Regex guards (credentials and personal data)"
date: 2026-12-18T12:00:00Z
draft: false
description: "Reject credentials with a regex guard, mask email and card numbers before the model sees them, audit phone numbers, and mask personal data in the answer."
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

Regex guards are pattern matching: fast, free, and predictable. This lesson rejects credentials, hides email addresses and card numbers before they reach the model, and masks personal data in the answer on the way back.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/P9TPoxansA8" title="agentgateway 5.2: Regex guards (credentials and personal data)" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/P9TPoxansA8).

## Regex guards

A regex guard matches text against a pattern. It is fast, it costs nothing to run, and the same input always gets the same result. The guards in this lesson sit under `llm.policies.guardrails`, so they apply to every model and work the same on all three paths. Start from your lesson 4.3 config, or the lab's `start/config.<your path>.yaml`.

Requests that contain a credential get rejected. Email addresses and card numbers get masked. Phone numbers get audited, so you can see how often they appear before deciding what to do. On the way back, the model's answers get their emails and social security numbers masked. PII, personally identifiable information, is personal data that identifies someone, like an email or a card number. The built-in patterns are `email`, `phoneNumber`, `ssn`, `creditCard`, and `caSin`. Masked text becomes `<EMAIL_ADDRESS>`, `<CREDIT_CARD>`, or `<SSN>`.

The first request guard rejects with two patterns. One matches anything that looks like `api_key=...`, `password`, or `secret`. The other matches anything that looks like an OpenAI-style key, `sk-...`. The `rejection` block sets the status code to 400 and a JSON body, so apps get an error they can read. A request with `api_key=abc123` gets `400` and `{"error":{"message":"Request contains a credential","code":"credentials_detected"}}`. The model never sees that request.

The next guard writes no regex of its own. `email` and `creditCard` are built in, with `action: mask`. A separate guard uses `builtin: phoneNumber` with `action: audit`. Ask the model to summarize a message that contains Bob's email and a card number. The answer talks about an email address and a card. The model received the placeholders `<EMAIL_ADDRESS>` and `<CREDIT_CARD>`. The `creditCard` pattern also checks the card number's checksum (Luhn), so a string of random digits stays as it is.

A new guard can be wrong. Too strict, and it blocks real work. Start it in audit mode, watch what it flags in real traffic, tune the pattern, then switch the action to mask or reject. Only the `action` line changes when you enforce it. That is the safe way to roll out any guard.

A response guard checks the answer before the client gets it, in case the model repeats something it saw in a document or in its training. This lesson's response guard masks `ssn` and `email` in answers.

Every decision is recorded. The `request_logs` table lists what every guard did for each request, under `agw.ai.guardrails`. The credential request says reject, with the error `request rejected by regex guardrail`. The masked request says mask. A request with a phone number says audit. In the UI, rejected requests show up in **LLM → Logs** with their status. **LLM → Guardrails** is where you view and manage the guards.

With no `rejection` block, a rejected request gets a 403 with the text `The request was rejected due to inappropriate content`. That is fine for testing. For a real app, set your own status and JSON body, as this lesson does.

Reject what must never leave, mask what the model does not need, and audit what you are still deciding. Next is 5.3, webhook guardrails: your own policy service.

The demo in the video ran agentgateway v1.8.1 with local Ollama `qwen3:0.6b` on path A. The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`.

The docs pages this lesson follows: [Regex filters](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/regex/) and [Audit mode](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/).

## Code

The guardrails block is the same on all three paths. The `models` list under it stays as it was in lesson 4.3. This is the block from the Ollama end config:

```yaml
llm:
  policies:
    guardrails:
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
      response:
      - regex:
          action: mask
          rules:
          - builtin: ssn
          - builtin: email
  models:
  - name: course-chat
    # ... provider settings from lesson 4.3
```

A credential is rejected:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Debug this: api_key=abc123"}]}'
```

```json
{"error":{"message":"Request contains a credential","code":"credentials_detected"}}
```

Email and card numbers are masked before the model sees them:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Summarize: Bob (bob@example.com) paid with 4111 1111 1111 1111"}]}' \
  | jq -r '.choices[0].message.content'
```

Every guard's decision per request:

```sh
sqlite3 data/agw.db "select http_status, error, json_extract(attributes_json, '$.\"agw.ai.guardrails\"') from request_logs order by started_at desc limit 4"
```

```text
200||[{"phase":"request","guard":"regex","action":"allow"},{"phase":"request","guard":"regex","action":"allow"},{"phase":"request","guard":"regex","action":"allow"},{"phase":"response","guard":"regex","action":"mask"}]
200||[{"phase":"request","guard":"regex","action":"allow"},{"phase":"request","guard":"regex","action":"allow"},{"phase":"request","guard":"regex","action":"audit"},{"phase":"response","guard":"regex","action":"allow"}]
200||[{"phase":"request","guard":"regex","action":"allow"},{"phase":"request","guard":"regex","action":"mask"},{"phase":"request","guard":"regex","action":"allow"},{"phase":"response","guard":"regex","action":"allow"}]
400|request rejected by regex guardrail|[{"phase":"request","guard":"regex","action":"reject"}]
```

Check your work:

```sh
modules/05-guardrails/05-02-regex-guards/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/05-guardrails/05-02-regex-guards/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/05-guardrails/05-02-regex-guards/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [5.1 How guardrails work](/articles/2026-12-17-learn-agentgateway-5-1-how-guardrails-work/) · [video](https://youtu.be/cF5UlwpS0MU)
- Next: [5.3 Webhook guardrails: your own policy service](/articles/2026-12-18-learn-agentgateway-5-3-webhook/)
- Regex filters: [Regex filters](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/regex/)
- Audit mode: [Audit mode](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/overview/)
- Lab: [05-02-regex-guards](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/05-guardrails/05-02-regex-guards/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
