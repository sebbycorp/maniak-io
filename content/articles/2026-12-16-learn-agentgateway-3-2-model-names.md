---
title: "agentgateway 3.2: How model names are matched"
date: 2026-12-16T00:19:00Z
draft: false
description: "Match a requested model name with an exact name, a catch-all, a prefix, or a custom name, and see which models the gateway will accept."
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

Lesson 3.1 sent the first chat completion through the gateway with an exact model name. This lesson is how that gateway decides where a requested name goes: an exact name, a catch-all, a prefix, or a custom name you made up.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/rdMLTXiU5tk" title="agentgateway 3.2: How model names are matched" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/rdMLTXiU5tk).

## How model names are matched

When a request comes in asking for a model, three fields decide where it goes. `name` is matched against the model in the request. `params.model`, if you set it, replaces the model name before the request goes upstream. `transformation.model` is a small expression that rewrites the name. It runs last, so it wins.

Those fields give you a few patterns. An exact name, like `llama3.2:3b`. A catch-all, `*`, which matches anything. A prefix, like `local/*`, so clients say which provider they want. And a custom name, where the client asks for something you made up and you decide which real model answers.

Prefix pattern, path A: replace the `llm:` block with `name: "local/*"`, `provider: ollama`, and `transformation.model: llmRequest.model.stripPrefix("local/")`. Anything starting with `local/` goes to Ollama, and the transformation strips the prefix before sending, because Ollama has never heard of `local/llama`. The expression is written in CEL, a small expression language used later in the course. A request for `local/llama3.2:3b` comes back with `"model": "llama3.2:3b"`, the name that went upstream. On agentgateway v1.8.1 with Ollama `llama3.2:3b`, `jq .model` prints `"llama3.2:3b"`.

Paths B and C use the same shape with a different prefix. For OpenAI, `name: "openai/*"`, `provider: openAI`, `params.apiKey` is `"$OPENAI_API_KEY"`, and the transformation strips `openai/`. For Anthropic, `name: "anthropic/*"`, `provider: anthropic`, and `"$ANTHROPIC_API_KEY"`, stripping `anthropic/`.

Custom name: add a second entry, `name: course-chat`, with `params.model: "$COURSE_MODEL"`. The client asks for `course-chat`, and `params.model` says which real model to use. The value comes from `.env`, just like API keys do, so this one config works on all three paths. On path B, `COURSE_MODEL` is an OpenAI model. On path C, it is a Claude model. On path A, with `COURSE_MODEL` set to `llama3.2:3b`, a request for `course-chat` comes back with `"model": "llama3.2:3b"`. The same model answers, but the app only knows `course-chat`. If you swap the model next month, you change one line in the gateway, and no app changes at all.

Apps find out what they can ask for with the standard endpoint `/v1/models`. agentgateway answers it itself, from your config, without calling the provider, and lists `course-chat` and `local/*`. Asking for a model that isn't configured (`gpt-4o`) gets a clean 404, `model_not_found`. The gateway didn't even try to call anyone. Nothing reaches a provider unless your config says it can.

Exact names, a catch-all, prefixes, and custom names. The custom name separates what your apps ask for from which model you actually run. Next is 3.3, one endpoint, many API formats.

The docs pages this lesson follows: [Choose how to expose models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/#choose-how-to-expose-models) and [Models API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/models/).

## Chapters

- 0:00 Intro
- 0:14 Three fields
- 0:32 The patterns
- 2:00 /v1/models
- 2:35 Recap and what's next

## Code

```yaml
# 1. Replace the llm: block (path A: Ollama; lab/end/config.ollama.yaml)
llm:
  models:
  - name: "local/*"
    provider: ollama
    transformation:
      model: llmRequest.model.stripPrefix("local/")
  - name: course-chat
    provider: ollama
    params:
      model: "$COURSE_MODEL"
```

```yaml
# Path B: OpenAI (lab/end/config.openai.yaml)
llm:
  models:
  - name: "openai/*"
    provider: openAI
    params:
      apiKey: "$OPENAI_API_KEY"
    transformation:
      model: llmRequest.model.stripPrefix("openai/")
  - name: course-chat
    provider: openAI
    params:
      model: "$COURSE_MODEL"
      apiKey: "$OPENAI_API_KEY"
```

```yaml
# Path C: Anthropic (lab/end/config.anthropic.yaml)
llm:
  models:
  - name: "anthropic/*"
    provider: anthropic
    params:
      apiKey: "$ANTHROPIC_API_KEY"
    transformation:
      model: llmRequest.model.stripPrefix("anthropic/")
  - name: course-chat
    provider: anthropic
    params:
      model: "$COURSE_MODEL"
      apiKey: "$ANTHROPIC_API_KEY"
```

```sh
# 2. Try the prefix: the answer's model has no prefix, because the transformation removed it
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"local/llama3.2:3b","messages":[{"role":"user","content":"hi"}]}' | jq .model
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b):
# "llama3.2:3b"

# 3. Try the custom name: apps only ever see course-chat
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"hi"}]}' | jq .model
# "llama3.2:3b"

# 4. List the models: the gateway answers from your config without calling the provider
curl -s localhost:4000/v1/models | jq '.data[].id'
# "course-chat"
# "local/*"

# 5. Ask for a model you didn't configure
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"gpt-4o","messages":[{"role":"user","content":"hi"}]}' | jq
# {
#   "error": {
#     "message": "Model not found",
#     "type": "invalid_request_error",
#     "code": "model_not_found"
#   }
# }
# HTTP 404
```

```yaml
# ~/agw-course/config.yaml (lab end, path A: Ollama)
# yaml-language-server: $schema=https://agentgateway.dev/schema/config
config:
  database:
    url: sqlite://./data/agw.db
gateways:
  default:
    port: 4000
ui:
  gateways: default
routes:
- name: echo
  matches:
  - path:
      pathPrefix: /echo
  backends:
  - host: 127.0.0.1:8000
llm:
  models:
  - name: "local/*"
    provider: ollama
    transformation:
      model: llmRequest.model.stripPrefix("local/")
  - name: course-chat
    provider: ollama
    params:
      model: "$COURSE_MODEL"
```

Check your work:

```sh
modules/03-providers/03-02-model-names/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/03-providers/03-02-model-names/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/03-providers/03-02-model-names/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [3.1 LLM quickstart: your model through the gateway](/articles/2026-12-16-learn-agentgateway-3-1-llm-quickstart/) · [video](https://youtu.be/BmDzBhmrG6w)
- Next: [3.3 One endpoint, many API formats](/articles/2026-12-16-learn-agentgateway-3-3-api-formats/)
- Lab: [03-02-model-names](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/03-providers/03-02-model-names/lab)
- Choose how to expose models: [Choose how to expose models](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/#choose-how-to-expose-models)
- Models API: [Models API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/models/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
