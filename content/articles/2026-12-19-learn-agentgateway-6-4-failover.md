---
title: "agentgateway 6.4: Failover: when a model goes down"
date: 2026-12-19T19:35:00Z
draft: false
description: "Give the gateway a backup model, so when the first choice stops answering, later requests move to the backup on their own."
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

Providers have outages. Local servers crash. This lesson gives the gateway a backup plan, so when the main model stops answering, traffic moves to another one on its own.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/Usn1hKAw2-g" title="agentgateway 6.4: Failover: when a model goes down" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/Usn1hKAw2-g).

## Failover: when a model goes down

Failover uses priority groups. Priority zero is the first choice. Priority one is the backup. Traffic goes to priority zero as long as it's healthy. When a target fails, the gateway evicts it: takes it out of rotation for a while. Once every target in a priority group is evicted, traffic moves to the next group. When the eviction time is up, the gateway tries the first choice again.

Start from your lesson 6.3 end config, or the lab's `start/config.<your path>.yaml`. That config already has the internal models `small` and `large`, and the virtual models `fast`, `smart`, and `ab`.

Add a model named `broken` that can't be reached, to play the part of a provider that's down. Path A is shown below. The lab has all three paths. `broken` points at a port where nothing listens. Its health block says: evict it after one failure, for thirty seconds.

Then add the virtual model `resilient`. First choice `broken`, backup `large`. Apps call `resilient`.

Send three requests. You get 503, then 200, 200. The request that discovers the outage fails. The gateway evicts `broken`, and every request after that goes to the backup.

Why does the first request fail? Failover changes where the next requests go. It doesn't resend the one that just failed. That's the client's job, and most SDKs already do it: the OpenAI SDK retries a 503 twice by default.

Let the client retry. Wait 30 seconds for the eviction to expire, then run the OpenAI SDK client from lesson 4.2 with `GATEWAY_MODEL=resilient`. The app got its answer. In the gateway log you'd see two requests: a 503 from `broken`, then a 200 from `large`, because the SDK retried and the gateway had already moved on. The user never saw the outage.

Without a health block, a virtual model with more than one priority group still evicts on server errors and connection failures, for three seconds, getting longer each time it repeats. Add a health block to tune it: how many failures before eviction, how long it lasts, or an expression that also treats a 429 rate limit as unhealthy.

Compared with the start config, which is the lesson 6.3 end config, this lesson adds the `broken` model and the `resilient` virtual model. Path B (OpenAI) and path C (Anthropic) get the same model and virtual model in their own configs.

Priority groups for the order, eviction to step around a failure, and client retries for the request that hits it first. Next is 6.5, conditional routing: tiers from a header.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The small and large models name `$COURSE_MODEL_SMALL` and `$COURSE_MODEL` the same way.

The docs page this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/). Client retries: [OpenAI SDK retries](https://github.com/openai/openai-python#retries).

## Code

The `broken` model of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: broken
    visibility: internal
    provider: ollama
    params:
      model: "$COURSE_MODEL"
      baseUrl: http://localhost:11999/v1
    health:
      eviction:
        consecutiveFailures: 1
        duration: 30s
```

`broken` points at a port where nothing listens. Its health block says: evict it after one failure, for thirty seconds.

The `resilient` virtual model:

```yaml
  - name: resilient
    routing:
      failover:
        targets:
        - model: broken
          priority: 0
        - model: large
          priority: 1
```

`resilient`: first choice `broken`, backup `large`.

Send three requests:

```sh
for i in 1 2 3; do
  curl -s -o /dev/null -w '%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
    -d '{"model":"resilient","messages":[{"role":"user","content":"hi"}]}'
done
```

```text
503
200
200
```

503, then 200, 200. The request that discovers the outage fails. The gateway evicts `broken`, and every request after that goes to the backup.

Wait 30 seconds for the eviction to expire, then let the client retry:

```sh
GATEWAY_MODEL=resilient .venv/bin/python clients/openai_chat.py
```

```text
An AI gateway acts as a bridge between disparate networks, facilitating seamless integration and data flow between platforms.
[model: llama3.2:3b, 227 tokens]
```

The app got its answer. In the gateway log you'd see two requests: a 503 from `broken`, then a 200 from `large`, because the SDK retried and the gateway had already moved on.

```text
19:22:21.790  503  broken (localhost:11999)
19:22:28.530  200  large (Ollama)
```

Check your work. The check starts the Module 5 webhook itself. It sends three requests to `resilient` and expects 503, 200, 200. It checks that the backup `large` answered last, and that `broken` has a health block that evicts after one failure.

```sh
modules/06-routing/06-04-failover/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-04-failover/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-04-failover/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.3 Weighted routing: test a new model safely](/articles/2026-12-19-learn-agentgateway-6-3-weighted/) · [video](https://youtu.be/aFZg6DSLmm4)
- Next: [6.5 Conditional routing: tiers from a header](/articles/2026-12-19-learn-agentgateway-6-5-conditional/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- OpenAI SDK retries: [Retries](https://github.com/openai/openai-python#retries)
- Lab: [06-04-failover](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-04-failover/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
