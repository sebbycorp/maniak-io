---
title: "agentgateway 6.7: Hybrid routing: local first, cloud as backup"
date: 2026-12-20T13:32:00Z
draft: false
description: "Send everyday traffic to a local model, and fail over to a cloud model when the laptop is asleep or the local server is down."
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

Your local model handles everyday traffic for free. When it can't, because your laptop is asleep or the server is down, a cloud model takes over. Same app, same model name.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/0zUMJJ1Iy4E" title="agentgateway 6.7: Hybrid routing: local first, cloud as backup" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/0zUMJJ1Iy4E).

## Hybrid routing: local first, cloud as backup

This is the last routing lesson, and it puts the module together. This lesson is optional. It needs two paths, Ollama and an OpenAI or Anthropic key. If you only have one, watch along. It's the same failover from lesson 6.4, with a real reason to use it.

Start from your lesson 6.6 end config, or the lab's `start/config.yaml`. That config already has the internal models `small`, `large`, and `broken`, and the virtual models `fast`, `smart`, `ab`, `resilient`, `tiered`, and `auto`.

Add a local model, a cloud model, and a virtual model. OpenAI is shown below. The lab also has Anthropic. `local-llama`, our Ollama model, is priority zero. `cloud-openai` is priority one. With two priority groups, the gateway evicts a target that fails, even without a health block. Apps call `hybrid`. With Anthropic, use `hybrid-claude` instead. It fails over to `cloud-anthropic`. The lab's end config also removes the `authorization` and `x-api-key` request headers on `cloud-openai`.

Try it. Llama answered: `llama3.2:3b`.

Now quit Ollama, then send the same request a few times. The first one fails while the gateway discovers Ollama is gone. After that, the cloud model answers. While Ollama stays down, the gateway checks it again every so often, and the request that does the checking fails too. The wait grows each time. Client retries hide it, or you can add a health block with a longer eviction.

Start Ollama again, and traffic goes back to local at the next check.

In **LLM → Logs** you can see the switch: provider ollama, then openai, then back, with the failed requests logged as 503 (`upstream call failed: Connect: Connection refused`). Once we add prices in the cost module, you'll see exactly what the outage cost.

Compared with the start config, which is the lesson 6.6 end config, this lesson adds the `local-llama`, `cloud-openai`, and `cloud-anthropic` models, plus the `hybrid` and `hybrid-claude` virtual models.

Routing means transformations to control requests, virtual models to name what apps use, weights to test, failover to survive outages, conditions and callouts to choose, and local first with a cloud backup. Next module: observability, seeing everything the gateway does.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The cloud models name `$OPENAI_MODEL` and `$ANTHROPIC_MODEL` the same way.

The docs pages this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/) and [Multiple LLM providers](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/multiple-llms/).

## Code

The local model, the OpenAI cloud model, and the `hybrid` virtual model of the end config, from `lab/end/config.yaml`:

```yaml
  - name: local-llama
    visibility: internal
    provider: ollama
    params:
      model: llama3.2:3b
  - name: cloud-openai
    visibility: internal
    provider: openAI
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$OPENAI_MODEL"
      apiKey: "$OPENAI_API_KEY"
  virtualModels:
  - name: hybrid
    routing:
      failover:
        targets:
        - model: local-llama
          priority: 0
        - model: cloud-openai
          priority: 1
```

`local-llama`, our Ollama model, is priority zero. `cloud-openai` is priority one. With Anthropic, the same file adds `cloud-anthropic` and `hybrid-claude`.

Try it:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"hybrid","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
```

Real output from the video's demo run (agentgateway v1.8.1 with local Ollama, lesson 6.7 end config):

```text
llama3.2:3b
```

Llama answered. Now quit Ollama, then send the same request a few times:

```text
#1  HTTP 503     # first request fails: the gateway discovers Ollama is gone
#2  gpt-4o-mini  # the cloud model answers
#3  HTTP 503     # re-check of the local model fails
#4  gpt-4o-mini
#5  gpt-4o-mini
#6  HTTP 503     # re-check fails again (the wait grows)
```

The first one fails while the gateway discovers Ollama is gone. After that, the cloud model answers. While Ollama stays down, the gateway checks it again every so often, and the request that does the checking fails too. The wait grows each time, and client retries hide it, or you can add a health block with a longer eviction.

Start Ollama again, and traffic goes back to local at the next check:

```text
#1  gpt-4o-mini  # still the cloud, until the next check
#2  gpt-4o-mini
#3  gpt-4o-mini
#4  llama3.2:3b  # back to local at the next check
```

Check your work. This lesson needs Ollama running plus a cloud key and model in `.env`. `hybrid` should answer from `llama3.2:3b`. The check starts the Module 5 webhook itself.

```sh
modules/06-routing/06-07-hybrid/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-07-hybrid/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-07-hybrid/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.6 Callout routing: let your code pick the model](/articles/2026-12-19-learn-agentgateway-6-6-callout/) · [video](https://youtu.be/xX-oyvTfs68)
- Next: [14.1 Two ways to run it](/articles/2026-12-20-learn-agentgateway-14-1-two-ways/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- Multiple LLM providers: [Multiple LLM providers](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/multiple-llms/)
- Lab: [06-07-hybrid](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-07-hybrid/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
