---
title: "agentgateway 4.3: Claude Code through the gateway"
date: 2026-12-17T00:29:00Z
draft: false
description: "Point Claude Code at the gateway with ANTHROPIC_BASE_URL and the placeholder token agentgateway-local, then drop the client's authorization and x-api-key headers on paths A and B."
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

Claude Code is a coding agent that runs in your terminal, and one question can turn into dozens of model calls. This lesson points it at the gateway, then stops the client's credentials from passing through on paths A and B.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/iAX2OCJhERU" title="agentgateway 4.3: Claude Code through the gateway" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/iAX2OCJhERU).

## Claude Code through the gateway

Anthropic supports Claude Code through a gateway when the model behind it is Claude. That is path C. On paths A and B the gateway translates Claude Code's requests to other models, like a local Llama. It can work, but Anthropic doesn't support it, and a three-billion-parameter model is far too small to be a coding agent. On those paths, do the lab for the traffic, not the coding.

Claude Code needs two variables. `ANTHROPIC_BASE_URL` is the gateway address, `http://localhost:4000`. `ANTHROPIC_AUTH_TOKEN` is the credential Claude Code sends to the gateway. The gateway doesn't check it yet, so this lesson uses the placeholder `agentgateway-local`. In the cost module that value becomes a virtual key, one per developer. A third variable, `CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1`, tells Claude Code to ask the gateway which models it has, so `course-chat` shows up in Claude Code's model picker.

Install Claude Code with `npm install -g @anthropic-ai/claude-code`. Test the connection first with a curl request to `/v1/messages`. A `type` of `"message"` means the address and the model both work. Then start it with `claude --model course-chat`.

Claude Code 2.1.351 prints a notice that it doesn't recognize `course-chat`, and that the context is assumed to be 1m tokens. The lab notes say 200k, which is the window the recording script assumed. The notice is expected. `course-chat` is a name made up in the gateway, and it doesn't stop anything.

Inside Claude Code, `/status` shows the Anthropic base URL (`http://localhost:4000`, the gateway) and the auth token from the variable. That confirms the traffic goes through the gateway. This run was Claude Code 2.1.351, not logged in to Anthropic, pointed at agentgateway v1.8.1 with Ollama `llama3.2:3b` and `COURSE_MODEL` set to `llama3.2:3b`. The status screen reads version `2.1.351`, auth token `ANTHROPIC_AUTH_TOKEN`, base URL `http://localhost:4000`, model `course-chat`.

Ask it something about the repo, for example "What files are in this folder, and what does tools/echo.py do?", and open **LLM → Logs**. Each tool use, each file read, and each step of its reasoning is another model call, and the input tokens climb because every call sends the conversation so far. Some calls go to `/v1/messages/count_tokens`, Claude Code checking how big its context is. The gateway answers those too.

On this path A run, `llama3.2:3b` did not use tools, so one question did not turn into dozens of calls. The gateway log has seven rows: the curl connection test (26/8 tokens), model discovery (`GET /v1/models`), the `count_tokens` check (`POST /v1/messages/count_tokens`, status 200), a `HEAD /api/hello` from Claude Code (status 400), model discovery again, Claude Code's session call (819/13), and its answer to the question (4203/132).

Client keys can leak. Claude Code sends its token to the gateway in the `Authorization` header. On the Anthropic provider the gateway removes that credential and puts in its own key. On Ollama the client's `Authorization` and `x-api-key` headers can pass straight through to the backend. On OpenAI, `x-api-key` passes through. Never give a client your real provider key. On paths A and B, add `requestHeaders.remove` for `authorization` and `x-api-key` on each model, so the client's credentials stop at the gateway. The gateway's own provider key is still added after that, so requests keep working. Path C is unchanged.

The start config is the lesson 3.2 end config. On path A that is `name: "local/*"` with `transformation.model` stripping the `local/` prefix, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. The end config adds `requestHeaders.remove` on both models for paths A and B. A curl request imitating Claude Code, with `Authorization: Bearer` and `x-api-key`, was sent through a small header-logging proxy in front of Ollama. On the start config both headers reach Ollama, `authorization: Bearer agentgateway-local` and `x-api-key: agentgateway-local`. On the end config those two headers are gone. The body is the same: model `llama3.2:3b`, the text `hi`.

So: two variables point Claude Code at the gateway, `/status` confirms it, and the logs show you exactly what an agent costs. Next is 4.4, Codex, OpenCode and other agents.

The docs pages this lesson follows: [Claude Code](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/claude-code/), [Connect Claude Code to an LLM gateway](https://code.claude.com/docs/en/llm-gateway-connect), and [Token count API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/token-count/).

## Chapters

- 0:00 Intro
- 0:15 Supported setup
- 0:43 Two variables
- 2:06 Client keys can leak
- 2:41 Recap and what's next

## Code

```sh
# 1. Install Claude Code
npm install -g @anthropic-ai/claude-code

# 2. Point it at the gateway (placeholder token; the gateway doesn't check client keys yet)
export ANTHROPIC_BASE_URL=http://localhost:4000
export ANTHROPIC_AUTH_TOKEN=agentgateway-local
export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1

# 3. Test the connection first
curl -s "$ANTHROPIC_BASE_URL/v1/messages" \
  -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" -H 'anthropic-version: 2023-06-01' \
  -H 'content-type: application/json' \
  -d '{"model":"course-chat","max_tokens":20,"messages":[{"role":"user","content":"hi"}]}' | jq .type
# "message"

# 4. Start Claude Code and run /status
claude --model course-chat
```

```text
# Claude Code /status (real screen, Claude Code 2.1.351 through agentgateway)
Settings:  Status  Config  Usage  Stats
Version:            2.1.351
Auth token:         ANTHROPIC_AUTH_TOKEN
Anthropic base URL: http://localhost:4000
Model:              course-chat
```

```yaml
# Start: the lesson 3.2 end config (Path A: Ollama)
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
# End: paths A and B, the client's credentials stop at the gateway (Path A: Ollama)
llm:
  models:
  - name: "local/*"
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    transformation:
      model: llmRequest.model.stripPrefix("local/")
  - name: course-chat
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL"
```

```yaml
# End: Path B (OpenAI), same requestHeaders.remove
llm:
  models:
  - name: "openai/*"
    provider: openAI
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      apiKey: "$OPENAI_API_KEY"
    transformation:
      model: llmRequest.model.stripPrefix("openai/")
  - name: course-chat
    provider: openAI
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL"
      apiKey: "$OPENAI_API_KEY"
```

```yaml
# Path C (Anthropic): unchanged, the Anthropic provider replaces the client's credential itself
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

```http
# Lab start config (Path A): the client's credentials are passed through to Ollama
POST /v1/responses HTTP/1.1
content-type: application/json
user-agent: curl/8.14.1
accept: */*
authorization: Bearer agentgateway-local
x-api-key: agentgateway-local
anthropic-version: 2023-06-01
host: localhost
content-length: 150
{"input":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hi"}]}],"model":"llama3.2:3b","max_output_tokens":20,"stream":false}
```

```http
# Lab end config (Path A): authorization and x-api-key removed
POST /v1/responses HTTP/1.1
anthropic-version: 2023-06-01
user-agent: curl/8.14.1
accept: */*
content-type: application/json
host: localhost
content-length: 150
{"input":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hi"}]}],"model":"llama3.2:3b","max_output_tokens":20,"stream":false}
```

```text
# What Claude Code sent through the gateway, as the gateway logged it (agctl-style log, Path A)
TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
2026-12-17 11:43:04  200     4139ms    ollama    llama3.2:3b  26/8            -     01a284e2-c8c1-70ce-89fc-b72b722bfa28
2026-12-17 11:43:04  200     0ms       -         -            -               -     01a284e2-c8ce-726b-a2ad-7ffbf017314d
2026-12-17 11:43:04  200     103ms     -         -            -               -     01a284e2-c93d-75cc-b380-2098db5fe6b7
2026-12-17 11:43:04  400     0ms       -         -            -               -     01a284e2-c99f-75b0-96f2-c88a77d48ea5
2026-12-17 11:43:05  200     0ms       -         -            -               -     01a284e2-c9fc-7142-9507-5967910d9bee
2026-12-17 11:43:31  200     5244ms    ollama    llama3.2:3b  819/13          -     01a284e3-3053-7547-b817-45d2be93c95f
2026-12-17 11:44:08  200     42380ms   ollama    llama3.2:3b  4203/132        -     01a284e3-c180-7227-8869-46e5bf59556e
```

Check your work:

```sh
modules/04-clients/04-03-claude-code/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/04-clients/04-03-claude-code/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/04-clients/04-03-claude-code/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [4.2 The OpenAI and Anthropic SDKs](/articles/2026-12-17-learn-agentgateway-4-2-sdks/) · [video](https://youtu.be/K83dG9C-t0Q)
- Next: [4.4 Codex, OpenCode and other agents](/articles/2026-12-17-learn-agentgateway-4-4-codex-and-opencode/)
- Lab: [04-03-claude-code](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/04-clients/04-03-claude-code/lab)
- Claude Code: [Claude Code](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/claude-code/)
- Connect Claude Code to an LLM gateway: [Connect Claude Code to an LLM gateway](https://code.claude.com/docs/en/llm-gateway-connect)
- Token count API: [Token count API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/token-count/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
