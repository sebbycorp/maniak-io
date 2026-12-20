---
title: "agentgateway 6.6: Callout routing: let your code pick the model"
date: 2026-12-20T01:40:00Z
draft: false
description: "Let your own service pick the model on every request, with a fallback if that service can't be reached."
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

Rules in config get you far. Sometimes the choice needs real logic: how long the prompt is, whether it contains code, how much budget is left today. Callout routing lets the gateway ask your own service which model to use, on every request.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/xX-oyvTfs68" title="agentgateway 6.6: Callout routing: let your code pick the model" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/xX-oyvTfs68).

## Callout routing: let your code pick the model

For a callout virtual model, the gateway sends a POST to your router with whatever you choose from the request, here the messages. Your router answers with JSON, like `{"model": "large"}`. The gateway reads the model name from that answer and sends the request there.

Start from your lesson 6.5 end config, or the lab's `start/config.<your path>.yaml`. That config already has the internal models `small` and `large`, and the virtual models `fast`, `smart`, `ab`, `resilient`, and `tiered`.

Start the router in a second terminal. It listens on `http://127.0.0.1:8200`. Our router is a small Python service with two rules. Short questions go to `small`. Long prompts, over 400 characters, or anything that looks like code, go to `large`. You'd replace these with your own rules, or with a small classifier model.

Add a virtual model named `auto` to `llm.virtualModels`. Path A is shown below. The lab has all three paths. `host` is the router. `body` is a CEL expression that builds what we send it: just the messages. `transformation` reads the router's answer: `callout.body.model`. And `failureMode` says: if the router can't be reached, use `small`. Apps call `auto`.

Try a short question and a code question. On path A, the short question went to the 1b model, the code to the 3b. The router's terminal says why: short question, then looks like code.

Stop the router with Ctrl+C and ask the code question again. The router is down, and the request still got an answer, from the fallback, `small`. Without `failureMode`, the gateway fails closed: a 503 with the code `virtual_model_callout_failed`. The demo checked that with `failureMode` removed and the router down.

Two settings for production. A cache: the gateway can remember the router's answer for a session, so it doesn't call the router on every message. And a timeout, ten seconds by default, which you'll want much shorter, because every request waits for the router. The agentgateway repo has full examples with real routers.

Compared with the start config, which is the lesson 6.5 end config, this lesson adds only the `auto` virtual model, plus the new file `lab/router.py`. Path B (OpenAI) and path C (Anthropic) get the same virtual model in their own configs.

The gateway asks, your code decides, and a fallback keeps things running if your router doesn't answer. Next is 6.7, hybrid routing: local first, cloud as backup.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The small and large models name `$COURSE_MODEL_SMALL` and `$COURSE_MODEL` the same way.

The docs page this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/). Example routers: [agentgateway examples](https://github.com/agentgateway/agentgateway/tree/v1.8.1/examples).

## Code

The `auto` virtual model of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: auto
    routing:
      callout:
        host: http://127.0.0.1:8200/route
        body: '{"messages": llmRequest.messages}'
        transformation:
          model: callout.body.model
        failureMode:
          fallback: small
```

`host` is the router. `body` is a CEL expression that builds what we send it: just the messages. `transformation` reads the router's answer: `callout.body.model`. And `failureMode` says: if the router can't be reached, use `small`.

The decision part of `lab/router.py`:

```python
LONG = 400  # characters
CODE = re.compile(r"```|\bdef |\bclass |\bfunction\b|\bstack trace\b|\bTraceback\b|\bregex\b|\bSQL\b", re.I)

def choose(messages):
    prompt = " ".join(text_of(m.get("content")) for m in messages if m.get("role") == "user")
    if len(prompt) > LONG:
        return "large", f"long prompt ({len(prompt)} chars)"
    if CODE.search(prompt):
        return "large", "looks like code"
    return "small", "short question"
```

Short questions go to `small`. Long prompts, over 400 characters, or anything that looks like code, go to `large`.

Start the router in a second terminal:

```sh
python3 modules/06-routing/06-06-callout/lab/router.py
```

Try a short question and a code question:

```sh
ask() { curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d "{\"model\":\"auto\",\"messages\":[{\"role\":\"user\",\"content\":\"$1\"}]}" | jq -r .model; }
ask "What is the capital of France?"
ask "Explain this: def add(a, b): return a + b"
```

Real output from the video's demo run (agentgateway v1.8.1 with local Ollama, lesson 6.6 end config):

```text
llama3.2:1b
llama3.2:3b
```

The router's terminal, meanwhile:

```text
router listening on http://127.0.0.1:8200
route -> small  short question
route -> large  looks like code
```

The short question went to the 1b model, the code to the 3b. And the router's terminal says why: short question, then looks like code.

Stop the router with Ctrl+C, then:

```sh
ask "Explain this: def add(a, b): return a + b"
```

```text
llama3.2:1b
```

The router is down, and the request still got an answer, from the fallback, `small`.

Without `failureMode`, the gateway fails closed: a 503 with the code `virtual_model_callout_failed`. Checked in the demo with `failureMode` removed and the router down:

```text
{"error":{"message":"Virtual model auto callout failed","type":"invalid_request_error","code":"virtual_model_callout_failed"}}
HTTP 503
```

Check your work. The check starts the Module 5 webhook itself, and it starts its own router on port 8200, so stop yours first. A short question to `auto` should use `$COURSE_MODEL_SMALL`, a code question `$COURSE_MODEL`, and with the router stopped the code question falls back to `$COURSE_MODEL_SMALL`.

```sh
modules/06-routing/06-06-callout/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-06-callout/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-06-callout/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.5 Conditional routing: tiers from a header](/articles/2026-12-19-learn-agentgateway-6-5-conditional/) · [video](https://youtu.be/ZZQH4RoIny0)
- Next: [6.7 Hybrid routing: local first, cloud as backup](/articles/2026-12-20-learn-agentgateway-6-7-hybrid/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- Example routers: [agentgateway examples](https://github.com/agentgateway/agentgateway/tree/v1.8.1/examples)
- Lab: [06-06-callout](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-06-callout/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
