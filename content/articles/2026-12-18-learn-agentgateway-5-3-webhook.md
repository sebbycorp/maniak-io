---
title: "agentgateway 5.3: Webhook guardrails (your own policy service)"
date: 2026-12-18T12:02:00Z
draft: false
description: "Call your own policy service on every request and every answer: reject competitor questions, mask an internal project name, and stop confidential answers."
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

Regex can't know your company's rules: which competitors your assistant shouldn't talk about, which project names are secret, which answers need a human review. This lesson has the gateway call your own service, a webhook, on every request and every answer.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/LjJFGhHeAjs" title="agentgateway 5.3: Webhook guardrails (your own policy service)" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/LjJFGhHeAjs).

## Webhook guardrails

A webhook is a small web service of yours that another system calls over HTTP. Here the gateway calls it with each request and each answer, and your service replies with a decision. Start from your lesson 5.2 end config, or the lab's `start/config.<your path>.yaml`.

The contract is small. Before the model, the gateway sends `POST /request` with `{"body": {"messages": [...]}}`. After the model, it sends `POST /response` with `{"body": {"choices": [...]}}`. Your service answers with an action. `{"action": {}}` means pass, and the content continues unchanged. `{"action": {"body": {...}, "reason": "..."}}` means mask, and the gateway uses that content instead. `{"action": {"status_code": 451, "body": "...", "reason": "..."}}` means reject, and the gateway sends that response to the client.

`lab/policy_webhook.py` is under a hundred lines of standard Python, with no libraries. It has three example policies. Questions about a competitor, AcmeAI or Globex, get rejected with status 451. An internal project name, "Project Falcon", gets masked to `[internal project]` before the model sees it. Any answer marked `CONFIDENTIAL` gets stopped on the way back with 403. Start it in a second terminal with `python3 modules/05-guardrails/05-03-webhook/lab/policy_webhook.py`. It listens on `127.0.0.1:8100`.

Add one webhook block to the end of the request guard list and one to the end of the response guard list. The gateway calls the service after the regex guards, because guards run in order.

A question about AcmeAI gets 451 and `This assistant can't discuss other vendors.` The webhook's terminal logs `/request reject competitor mentioned`. Ask about the status of Project Falcon and the model answers about "the project". It never saw the name. The webhook log says `/request mask internal codename masked`.

By default the gateway fails closed. When the webhook is down, every request gets a 503, `failed to process LLM request`, because a guard that can't run is treated as a guard that said no. That is the safe default for security checks. The gateway log says `failed to call prompt guard webhook: ... Connection refused`. If the check is nice-to-have rather than required, set `failureMode: failOpen` inside the webhook block, and requests continue when the webhook is unreachable. Put it beside `webhook:` instead, and `--validate-only` reports `unknown field failureMode`.

This is how you plug in anything: a data-loss-prevention scanner, a named-entity model that spots people's names, an internal approval system, or a partner product. The agentgateway docs list two partner guardrails, JEV and DeepKeep, that work this way. If it can answer an HTTP POST, it can be a guardrail.

The gateway asks, your service decides, and you choose whether a missing answer means no or yes. Next is 5.4, moderation and cloud guardrails.

The demo in the video ran agentgateway v1.8.1 with local Ollama `qwen3:0.6b` on path A, and the lab's `policy_webhook.py`. The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`.

The docs pages this lesson follows: [Custom webhooks](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/webhooks/) and [Partner guardrails](https://agentgateway.dev/docs/standalone/latest/integrations/llm/guardrails/deepkeep/).

## Code

The guardrails block with the webhook is the same on all three paths. The `models` list under it stays as it was in lesson 4.3. This is the block from the Ollama end config:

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
      - webhook:
          target:
            host: localhost:8100
      response:
      - regex:
          action: mask
          rules:
          - builtin: ssn
          - builtin: email
      - webhook:
          target:
            host: localhost:8100
  models:
  - name: course-chat
    # ... provider settings from lesson 4.3
```

The three policies in `lab/policy_webhook.py`:

```python
BLOCKED_TOPICS = re.compile(r"(?i)\b(acme ?ai|globex)\b")          # competitors
CODENAME = re.compile(r"(?i)\bproject falcon\b")                   # internal project
CONFIDENTIAL = re.compile(r"\bCONFIDENTIAL\b")                     # marked answers

def check_request(body):
    messages = body.get("messages", [])
    for m in messages:
        if BLOCKED_TOPICS.search(text_of(m.get("content"))):
            return {"status_code": 451, "body": "This assistant can't discuss other vendors.",
                    "reason": "competitor mentioned"}
    if any(CODENAME.search(text_of(m.get("content"))) for m in messages):
        masked = [{"role": m.get("role"), "content": CODENAME.sub("[internal project]", text_of(m.get("content")))}
                  for m in messages]
        return {"body": {"messages": masked}, "reason": "internal codename masked"}
    return {}

def check_response(body):
    for c in body.get("choices", []):
        if CONFIDENTIAL.search(text_of(c.get("message", {}).get("content"))):
            return {"status_code": 403, "body": "The answer contained confidential material.",
                    "reason": "confidential answer"}
    return {}
```

A competitor question is rejected by the webhook:

```sh
curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"How do you compare to AcmeAI?"}]}'
```

```text
This assistant can't discuss other vendors.
451
```

The internal project name is masked before the model sees it:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Write one line about the status of Project Falcon"}]}' \
  | jq -r '.choices[0].message.content'
```

Webhook stopped: fail closed (default):

```sh
curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"hello"}]}'
```

```text
failed to process LLM request
503
```

Let requests through when the webhook is down:

```yaml
      - webhook:
          target:
            host: localhost:8100
          failureMode: failOpen
```

Check your work. Stop your own webhook first. The check starts its own copy on port 8100.

```sh
modules/05-guardrails/05-03-webhook/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/05-guardrails/05-03-webhook/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/05-guardrails/05-03-webhook/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [5.2 Regex guards (credentials and personal data)](/articles/2026-12-18-learn-agentgateway-5-2-regex-guards/) · [video](https://youtu.be/P9TPoxansA8)
- Next: [5.4 Moderation and cloud guardrails](/articles/2026-12-18-learn-agentgateway-5-4-moderation-and-cloud/)
- Custom webhooks: [Custom webhooks](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/webhooks/)
- Partner guardrails: [Partner guardrails](https://agentgateway.dev/docs/standalone/latest/integrations/llm/guardrails/deepkeep/)
- Lab: [05-03-webhook](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/05-guardrails/05-03-webhook/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
