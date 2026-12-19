---
title: "agentgateway 6.2: Virtual models: fast and smart"
date: 2026-12-19T13:30:00Z
draft: false
description: "Give clients two names, fast and smart, and decide behind the gateway which real model each name means."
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

Your apps shouldn't care which model answers them. They should ask for what they need: something fast and cheap, or something smart. This lesson creates those two names, `fast` and `smart`, and decides behind the gateway what they mean.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/yB2w2HV6zY8" title="agentgateway 6.2: Virtual models: fast and smart" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/yB2w2HV6zY8).

## Virtual models: fast and smart

There are two layers. `llm.models` is the list of real models, each with a provider. `llm.virtualModels` is the list of names clients use, each with a rule that picks one or more real models. Each real model can be public, so clients can call it directly, or internal, so it can only be reached through a virtual model. Start from your lesson 6.1 end config, or the lab's `start/config.<your path>.yaml`.

Add two internal models under `llm.models`: `small` and `large`. On path A, `small` uses `$COURSE_MODEL_SMALL` and `large` uses `$COURSE_MODEL`. Set `COURSE_MODEL_SMALL` in `.env` if you have not already. Path A uses `llama3.2:1b`, pulled in lesson 0.2. Paths B and C use a smaller model from your provider. Then add the virtual models at the same level as `models`. `fast` sends everything to `small`. `smart` sends everything to `large`.

Check what clients see with `/v1/models`. The list includes `moderated-chat`, `course-chat`, `local/*`, `fast`, and `smart`. `small` and `large` aren't listed: they're internal.

Ask for `fast` and `smart`. On path A, `fast` answers with the 1b model and `smart` with the 3b. Ask for `small` directly and you get `model_not_found` (HTTP 404). Internal models are only reachable through a virtual model.

Why this pays off. Next month a better small model comes out. You change one line, the model under `small`, and every app that asks for `fast` gets it. No app deploys, no code changes.

Compared with the start config, which is the lesson 6.1 end config, this lesson adds the two internal models and the `virtualModels` block. Path B (OpenAI) and path C (Anthropic) get the same models and virtual names in their own configs.

Real models underneath, virtual names on top, and only the names you choose are visible. Next is 6.3, weighted routing: test a new model safely.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The small and large models name `$COURSE_MODEL_SMALL` and `$COURSE_MODEL` the same way.

The docs page this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/).

## Code

The internal models of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: small
    visibility: internal
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL_SMALL"
  - name: large
    visibility: internal
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL"
```

The virtual models:

```yaml
  virtualModels:
  - name: fast
    routing:
      weighted:
        targets:
        - model: small
          weight: 1
  - name: smart
    routing:
      weighted:
        targets:
        - model: large
          weight: 1
```

Check what clients see:

```sh
curl -s localhost:4000/v1/models | jq -r '.data[].id'
```

```text
moderated-chat
course-chat
local/*
fast
smart
```

`small` and `large` aren't listed: they're internal.

```sh
for m in fast smart; do
  curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
    -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" | jq -r .model
done
```

```text
llama3.2:1b
llama3.2:3b
```

`fast` answered with the 1b model, `smart` with the 3b.

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"small","messages":[{"role":"user","content":"hi"}]}' | jq .error.code
```

```text
"model_not_found"
```

Asking for `small` directly gets `model_not_found` (HTTP 404).

Check your work. The check starts the Module 5 webhook itself. It checks that `fast` and `smart` are listed, that `small` and `large` are hidden, that `fast` and `smart` route to the small and large models, and that a direct request for `small` gets HTTP 404.

```sh
modules/06-routing/06-02-virtual-models/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-02-virtual-models/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-02-virtual-models/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.1 Transformations: rewrite requests in flight](/articles/2026-12-18-learn-agentgateway-6-1-transformations/) · [video](https://youtu.be/MYlBwmOdqEY)
- Next: [6.3 Weighted routing: test a new model safely](/articles/2026-12-19-learn-agentgateway-6-3-weighted/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- Lab: [06-02-virtual-models](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-02-virtual-models/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
