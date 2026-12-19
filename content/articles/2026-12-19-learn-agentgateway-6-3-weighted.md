---
title: "agentgateway 6.3: Weighted routing: test a new model safely"
date: 2026-12-19T16:35:00Z
draft: false
description: "Send a share of traffic to a new model, keep the rest on the one you trust, and compare both sides in the request log."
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

You want to try a new model, but not on all your traffic at once. Weighted routing sends a share of requests to the new model, say ten percent, and the rest to the one you trust.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/aFZg6DSLmm4" title="agentgateway 6.3: Weighted routing: test a new model safely" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/aFZg6DSLmm4).

## Weighted routing: test a new model safely

Weights are relative. Ninety and ten means nine out of ten requests go to the first target. They don't have to add up to a hundred: three and one would be a 75-25 split. Each request is picked at random, so over many requests the split matches the weights.

Start from your lesson 6.2 end config, or the lab's `start/config.<your path>.yaml`. That config already has the internal models `small` and `large`, and the virtual models `fast` and `smart`.

Add a virtual model named `ab` to `llm.virtualModels`. `ab` sends ninety percent of requests to `large` and ten percent to `small`. Apps call `ab`. They don't know there's a test going on.

Send 40 requests to `ab` and count which model answered. On path A, most went to the 3b model and a few to the 1b. Run it again and the numbers change a little, because each request is picked at random. A second run gave 5 and 35. The lab README notes to expect roughly 36 and 4, not exactly.

Compare both sides in the request log. For each model, you get how many requests it handled and the average time they took. Add token counts and, after the cost module, cost. That's the data you need to decide whether the new model gets more traffic.

A typical rollout: ten percent, check the logs. Fifty percent, check again. Then a hundred, and the old model can go. Every step is a one-line change to a weight, and you can step back just as fast.

Compared with the start config, which is the lesson 6.2 end config, this lesson adds the `ab` virtual model. Path B (OpenAI) and path C (Anthropic) get the same virtual model in their own configs.

Weights split traffic, the logs tell you how each side did, and apps never notice. Next is 6.4, failover: when a model goes down.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The small and large models name `$COURSE_MODEL_SMALL` and `$COURSE_MODEL` the same way.

The docs page this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/).

## Code

The `ab` virtual model of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: ab
    routing:
      weighted:
        targets:
        - model: large
          weight: 90
        - model: small
          weight: 10
```

Send 40 requests and count which model answered:

```sh
for i in $(seq 40); do
  curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
    -d '{"model":"ab","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
done | sort | uniq -c
```

```text
      6 llama3.2:1b
     34 llama3.2:3b
```

Forty requests. Most went to the 3b model, a few to the 1b.

Compare both sides in the request log:

```sh
sqlite3 data/agw.db "select gen_ai_response_model, count(*), round(avg(duration_ms)) from request_logs where json_extract(attributes_json, '$.\"agw.ai.original_model\"') = 'ab' group by 1"
```

```text
llama3.2:1b|6|492.0
llama3.2:3b|34|2185.0
```

This is how you judge the test: per model, how many requests and the average time they took.

Check your work. The check starts the Module 5 webhook itself. It sends 60 requests to `ab` and checks that `large` got most of the traffic and that `small` got some.

```sh
modules/06-routing/06-03-weighted/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-03-weighted/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-03-weighted/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.2 Virtual models: fast and smart](/articles/2026-12-19-learn-agentgateway-6-2-virtual-models/) · [video](https://youtu.be/yB2w2HV6zY8)
- Next: [6.4 Failover: when a model goes down](/articles/2026-12-19-learn-agentgateway-6-4-failover/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- Lab: [06-03-weighted](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-03-weighted/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
