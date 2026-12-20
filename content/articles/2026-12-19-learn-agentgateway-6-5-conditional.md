---
title: "agentgateway 6.5: Conditional routing: tiers from a header"
date: 2026-12-19T22:31:00Z
draft: false
description: "Pick a model with a rule on the request, so free-tier traffic can go to the small model and everything else to the large one."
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

Sometimes the right model depends on who's asking. Free users get the small model, paying customers get the large one. Conditional routing picks a target with a rule you write.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/ZZQH4RoIny0" title="agentgateway 6.5: Conditional routing: tiers from a header" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/ZZQH4RoIny0).

## Conditional routing: tiers from a header

A conditional virtual model has a list of targets, each with a `when` expression in CEL. The gateway checks them in order and uses the first one that's true. A target with no `when` at the end catches everything else.

Start from your lesson 6.4 end config, or the lab's `start/config.<your path>.yaml`. That config already has the internal models `small` and `large`, and the virtual models `fast`, `smart`, `ab`, and `resilient`.

Add a virtual model named `tiered` to `llm.virtualModels`. Path A is shown below. The lab has all three paths. If the request has an `x-tier` header that says `free`, it goes to `small`. Everything else goes to `large`. Apps call `tiered`.

Try both. With the free header, the 1b model answers. Without it, the 3b. A request with `x-tier: premium` also went to the 3b, because only the free rule matched.

One warning. A header is something the client sends, so a client can lie about it. Here, any client could send `x-tier: premium`. In a real setup, the tier should come from something the client can't fake, like a claim in a verified token or the user tied to a virtual key. We'll do exactly that in the cost and security modules, with the same `when` expressions. Headers are fine for demos and internal tools.

Compared with the start config, which is the lesson 6.4 end config, this lesson adds only the `tiered` virtual model. Path B (OpenAI) and path C (Anthropic) get the same virtual model in their own configs.

Conditional routing turns a rule into a model choice, as long as the rule reads something you trust. Next is 6.6, callout routing: let your code pick the model.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`. The small and large models name `$COURSE_MODEL_SMALL` and `$COURSE_MODEL` the same way.

The docs page this lesson follows: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/). CEL expressions: [CEL reference](https://agentgateway.dev/docs/standalone/latest/reference/cel/).

## Code

The `tiered` virtual model of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: tiered
    routing:
      conditional:
        targets:
        - model: small
          when: request.headers["x-tier"] == "free"
        - model: large
```

If the request has an `x-tier` header that says `free`, it goes to `small`. Everything else goes to `large`.

Try both:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' -H 'x-tier: free' \
  -d '{"model":"tiered","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"tiered","messages":[{"role":"user","content":"hi"}]}' | jq -r .model
```

Real output from the video's demo run (agentgateway v1.8.1 with local Ollama, lesson 6.5 end config):

```text
llama3.2:1b
llama3.2:3b
```

With the free header, the 1b model. Without it, the 3b.

Check your work. The check starts the Module 5 webhook itself. It sends a request with `x-tier: free` and checks that `small` answered, then a request with `x-tier: premium` and checks that `large` answered.

```sh
modules/06-routing/06-05-conditional/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-05-conditional/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-05-conditional/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.4 Failover: when a model goes down](/articles/2026-12-19-learn-agentgateway-6-4-failover/) · [video](https://youtu.be/Usn1hKAw2-g)
- Next: [6.6 Callout routing: let your code pick the model](/articles/2026-12-19-learn-agentgateway-6-6-callout/)
- Virtual models: [Virtual models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/virtual-models/)
- CEL reference: [CEL](https://agentgateway.dev/docs/standalone/latest/reference/cel/)
- Lab: [06-05-conditional](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-05-conditional/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
