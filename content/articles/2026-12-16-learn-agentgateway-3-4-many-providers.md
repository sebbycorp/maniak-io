---
title: "agentgateway 3.4: Many providers, one gateway"
date: 2026-12-16T00:23:00Z
draft: false
description: "Add a second provider beside the lesson 3.2 Ollama entries, list both in one models response, and send the same prompt through one endpoint."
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

Lesson 3.3 sent three API formats to one model. This lesson puts a second provider behind that same endpoint, so one request format reaches a local model and a hosted one.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/CTNmKXhBWw0" title="agentgateway 3.4: Many providers, one gateway" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/CTNmKXhBWw0).

## Many providers, one gateway

So far the course has one provider. Real teams have several: a local model for private data, OpenAI for one job, Claude for another. In this lesson, two providers sit behind the same endpoint.

This lesson is optional. It needs two paths, Ollama plus an OpenAI or Anthropic key. If you only have one, watch along and pick it back up in the next module. Nothing later depends on it, except the hybrid routing lesson.

Start from the lesson 3.2 end config, path A, Ollama: `name: "local/*"` with `transformation.model` stripping the `local/` prefix, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. Add a second entry under `llm.models`, the same prefix pattern as before, for a second provider. That entry is `name: "openai/*"`, `provider: openAI`, `params.apiKey: "$OPENAI_API_KEY"`, and `transformation.model` stripping `openai/`. The key comes from the environment, so it is never in the file. For Anthropic it is the same block with anthropic in place of openai: `name: "anthropic/*"`, `provider: anthropic`, and `"$ANTHROPIC_API_KEY"`, stripping `anthropic/`.

One rule about those variables. The variable has to exist when the gateway starts. Empty is fine. If it does not exist at all, the gateway refuses to start with `environment variable not found`. Loading your `.env` file defines all of them. The lab end config lists `anthropic/*`. Starting that file when `ANTHROPIC_API_KEY` is not defined stops the gateway: `Error: error looking key 'ANTHROPIC_API_KEY' up: environment variable not found`.

Restart the gateway with `.env` loaded and list the models with `curl -s localhost:4000/v1/models | jq '.data[] | {id, owned_by}'`. Two providers, one list, and the `owned_by` field says which provider is behind each name. On agentgateway v1.8.1 with Ollama `llama3.2:3b`, `COURSE_MODEL` set to `llama3.2:3b`, and OpenAI, that list has 77 entries. `openai/*` lists every model the OpenAI key can reach. The excerpt includes `"id": "course-chat"` with `"owned_by": "ollama"`, `"id": "openai/chat-latest"` and `"id": "openai/gpt-4o-mini"` with `"owned_by": "openai"`, and `"id": "local/*"` with `"owned_by": "ollama"`.

Send the same prompt, "Name one planet", to `local/llama3.2:3b` and `openai/$OPENAI_MODEL`. Same endpoint, same request format, two different providers. With `OPENAI_MODEL` set to `gpt-4o-mini`, the answers are `Jupiter` and `Mars.`.

`agctl standalone logs` shows one log for both. The provider column says `ollama` and `openai`, with tokens for each. On this run the Ollama row is model `llama3.2:3b`, status 200, 2591ms, tokens `28/3`. The OpenAI row is model `gpt-4o-mini-2024-07-18`, status 200, 692ms, tokens `10/2`, cost `$0.000003`. Two earlier rows in the same log have no provider. When prices are added in the cost module, this becomes a spend report across every provider your company uses. In the UI, **LLM → Logs** shows the same calls. Filter **PROVIDERS** by `ollama` or `openai`, or filter by model.

What you get: the app has no provider SDKs, no keys, and no idea which company is behind a model name. It sends one request format to one URL, while keys, providers, and logs all live in the gateway. That's the providers module done: your model behind the gateway, names you control, any API format, and several providers in one place. Next is 4.1, curl, the Chat Playground and Client Setup.

The docs pages this lesson follows: [Multiple LLM providers](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/multiple-llms/) and [Providers](https://agentgateway.dev/docs/standalone/latest/documentation/llm/providers/).

## Chapters

- 0:00 Intro
- 0:13 Optional
- 1:28 What you get
- 1:43 Recap and what's next

## Code

```yaml
# Add a second entry under llm.models (Path A + OpenAI), next to the lesson 3.2 end entries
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
  - name: "openai/*"
    provider: openAI
    params:
      apiKey: "$OPENAI_API_KEY"
    transformation:
      model: llmRequest.model.stripPrefix("openai/")
```

```sh
# Restart the gateway with .env loaded. Every variable the config references must exist;
# empty is fine, but a missing one stops the gateway (lab end config with anthropic/*, ANTHROPIC_API_KEY not defined):
# Error: error looking key 'ANTHROPIC_API_KEY' up: environment variable not found

# 1. Two providers, one list: owned_by names the provider behind each model
curl -s localhost:4000/v1/models | jq '.data[] | {id, owned_by}'
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b + OpenAI; 77 entries, excerpt):
# {
#   "id": "course-chat",
#   "owned_by": "ollama"
# }
# {
#   "id": "openai/chat-latest",
#   "owned_by": "openai"
# }
# {
#   "id": "openai/gpt-4o-mini",
#   "owned_by": "openai"
# }
#   ...
# {
#   "id": "local/*",
#   "owned_by": "ollama"
# }

# 2. The same prompt to each provider
export OPENAI_MODEL=gpt-4o-mini
for m in local/llama3.2:3b "openai/$OPENAI_MODEL"; do
  curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
    -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"Name one planet\"}]}" | jq -r .choices[0].message.content
done
# Jupiter
# Mars.

# 3. One log for both providers, with tokens
agctl standalone logs
# TIME                 STATUS  DURATION  PROVIDER  MODEL                   TOKENS(IN/OUT)  COST       ID
# 2026-12-16 17:26:14  200     1ms       -         -                       -               -          01a280f6-9a4a-71db-b9cc-5eba6c62d36d
# 2026-12-16 17:26:14  200     0ms       -         -                       -               -          01a280f6-9a52-7753-95d2-359f0c2f1687
# 2026-12-16 17:26:17  200     2591ms    ollama    llama3.2:3b             28/3            -          01a280f6-a478-75d4-a798-65c25a4d3e85
# 2026-12-16 17:26:18  200     692ms     openai    gpt-4o-mini-2024-07-18  10/2            $0.000003  01a280f6-a738-734a-b850-4f5e4d1ae081
```

```yaml
# ~/agw-course/config.yaml (lesson 3.2 path A, plus the openai/* entry)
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
  - name: "openai/*"
    provider: openAI
    params:
      apiKey: "$OPENAI_API_KEY"
    transformation:
      model: llmRequest.model.stripPrefix("openai/")
```

Check your work:

```sh
modules/03-providers/03-04-many-providers/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/03-providers/03-04-many-providers/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/03-providers/03-04-many-providers/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [3.3 One endpoint, many API formats](/articles/2026-12-16-learn-agentgateway-3-3-api-formats/) · [video](https://youtu.be/O1L9gO6D63g)
- Next: [4.1 curl, the Chat Playground and Client Setup](/articles/2026-12-16-learn-agentgateway-4-1-curl-and-playground/)
- Lab: [03-04-many-providers](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/03-providers/03-04-many-providers/lab)
- Multiple LLM providers: [Multiple LLM providers](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/multiple-llms/)
- Providers: [Providers](https://agentgateway.dev/docs/standalone/latest/documentation/llm/providers/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
