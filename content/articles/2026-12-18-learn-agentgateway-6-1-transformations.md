---
title: "agentgateway 6.1: Transformations: rewrite requests in flight"
date: 2026-12-18T12:08:00Z
draft: false
description: "Rewrite fields in a request before it goes upstream, and cap max_tokens at 500 so no client can ask the provider for more."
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

Module 6 is about routing: which model answers each request, and what that request looks like when it gets there. This lesson starts with the second part. The gateway can rewrite fields before the request goes upstream, so you can enforce limits no client can get around.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/MYlBwmOdqEY" title="agentgateway 6.1: Transformations: rewrite requests in flight" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/MYlBwmOdqEY).

## Transformations: rewrite requests in flight

A transformation is a map. Each key is a field in the request, like `max_tokens` or `temperature`. Each value is a CEL expression that computes the new value from the original request, which you read as `llmRequest`. Module 3 already used one: the transformation that stripped a prefix from the model name, `model: llmRequest.model.stripPrefix("local/")`. Same feature, any field. Start from your lesson 5.5 end config, or the lab's `start/config.<your path>.yaml`, with the policy webhook from lesson 5.3 running.

Add this to the `course-chat` model. It caps `max_tokens` at 500. A client can ask for ten thousand tokens. The provider gets 500 at most. That's a cost limit no app can bypass.

```yaml
    transformation:
      max_tokens: "min(llmRequest.max_tokens, 500)"
```

Ask `course-chat` for a long story with `max_tokens` set to 10000. The completion uses 500 tokens. In the video's local demo, the same request against the lesson 5.5 config, without this cap, used 923 completion tokens.

If an expression fails, the gateway removes that field from the request and reports no error. If a client sends no `max_tokens`, `llmRequest.max_tokens` does not exist, so the expression cannot be evaluated, and the field is left out. Here that's fine. The provider uses its own default. In the demo, a request without `max_tokens` still returned HTTP 200. A typo does the same thing: the field quietly disappears. Test new expressions in the CEL Playground in the UI, under Tools, before you put them in your config.

Related settings cover other jobs. `finalTransformation` changes fields after the gateway converts the request to the provider's format. `requestHeaders` sets fixed headers, the same place client credentials are removed. `requestTransformation` can rewrite headers or the whole body. Most of the time, the plain `transformation` map is all you need.

Compared with the start config, which is the lesson 5.5 end config, only two lines are added to `course-chat`: `transformation:` and `max_tokens: "min(llmRequest.max_tokens, 500)"`. Path B (OpenAI) and path C (Anthropic) get the same two lines in their own configs.

Transformations let the gateway enforce what clients send, starting with a token cap. Next is 6.2, virtual models: fast and smart, names your apps use that you can point anywhere.

The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`.

The docs pages this lesson follows: [Transform requests](https://agentgateway.dev/docs/standalone/latest/documentation/llm/transformations/) and [CEL playground](https://agentgateway.dev/docs/standalone/latest/reference/cel/playground/).

## Code

The `course-chat` model of the end config, path A, from `lab/end/config.ollama.yaml`:

```yaml
  - name: course-chat
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL"
    transformation:
      max_tokens: "min(llmRequest.max_tokens, 500)"
```

A client asks for 10000 tokens. Completion stays at the cap:

```sh
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","max_tokens":10000,"messages":[{"role":"user","content":"Write a long story"}]}' \
  | jq '.usage.completion_tokens'
```

```text
500
```

Check your work. Stop your own webhook first. The check starts the Module 5 webhook itself. It checks that `course-chat` has the cap, that a request for 10000 tokens uses at most 500 completion tokens, and that a request with no `max_tokens` still returns HTTP 200.

```sh
modules/06-routing/06-01-transformations/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/06-routing/06-01-transformations/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/06-routing/06-01-transformations/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [5.5 Layered guardrails, and streaming](/articles/2026-12-18-learn-agentgateway-5-5-layered/) · [video](https://youtu.be/7hF5MraOCro)
- Next: [6.2 Virtual models: fast and smart](/articles/2026-12-19-learn-agentgateway-6-2-virtual-models/)
- Transform requests: [Transform requests](https://agentgateway.dev/docs/standalone/latest/documentation/llm/transformations/)
- CEL playground: [CEL playground](https://agentgateway.dev/docs/standalone/latest/reference/cel/playground/)
- Lab: [06-01-transformations](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/06-routing/06-01-transformations/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
