---
title: "agentgateway 4.4: Codex, OpenCode and other agents"
date: 2026-12-17T00:31:00Z
draft: false
description: "Point OpenCode and Codex at the gateway with the placeholder AGENTGATEWAY_API_KEY agentgateway-local, then read chat completions and Responses in one log."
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

Codex, from OpenAI, and OpenCode, an open-source agent, both reach the gateway with a few lines of config. This lesson checks which API format each one speaks before you connect it.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/7PkrDnV9ow0" title="agentgateway 4.4: Codex, OpenCode and other agents" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/7PkrDnV9ow0).

## Codex, OpenCode and other agents

Before you connect any agent, check which API format it speaks. OpenCode uses chat completions, which works on all three paths: A, Ollama; B, OpenAI; and C, Anthropic. Codex uses OpenAI's Responses API. That works on paths A and B. On path C the Anthropic provider rejects Responses requests, which lesson 3.3 covered, so Codex stays on paths A and B.

This lesson leaves the config alone. Use your lesson 4.3 config. On path A that is `name: "local/*"` with `requestHeaders.remove` for `authorization` and `x-api-key`, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. The lab start files are those same lesson 4.3 end configs, one per path. On path C, OpenCode still works. Codex does not: a Responses request gets a 400.

Set the gateway credential both tools send. The gateway doesn't check it yet, so this lesson uses the placeholder `agentgateway-local`. Export it as `AGENTGATEWAY_API_KEY`.

OpenCode reads `opencode.json` in the folder you run it in. The file describes a provider called `agentgateway`. The `npm` line, `@ai-sdk/openai-compatible`, says it speaks the OpenAI-compatible API. `baseURL` is the gateway with `/v1`, `http://localhost:4000/v1`. The API key comes from the environment variable, `{env:AGENTGATEWAY_API_KEY}`, so the value stays out of the file. The models list has `course-chat`, and the selected model is `agentgateway/course-chat`. Copy the lab file into the folder, then run `opencode run "List the files in tools/ and say what each one does"`.

Codex uses a profile file, copied to `~/.codex/agentgateway.config.toml`. `model_provider` is `"agentgateway"`. `base_url` is the gateway with `/v1`. `wire_api = "responses"` is the format Codex speaks. `env_key = "AGENTGATEWAY_API_KEY"` names the variable that holds the key Codex sends to the gateway. The provider name in the file is `"OpenAI via agentgateway"`. Start it with `codex --profile agentgateway -m course-chat` and ask it something about the repo, for example "Explain tools/echo.py".

This run was OpenCode 1.19.6 and Codex CLI 0.178.0, not logged in, pointed at agentgateway v1.8.1 with Ollama `llama3.2:3b` and `COURSE_MODEL` set to `llama3.2:3b`. Both clients sent the placeholder `AGENTGATEWAY_API_KEY=agentgateway-local`. `llama3.2:3b` is far too small to be a coding agent. OpenCode's answers were weak or garbled. It listed invented files in `tools/`, or printed raw tool-call JSON. Codex tried to run `echo.py` as a shell command and concluded it was not installed.

Then open **LLM → Logs**. Both agents appear in one log. OpenCode's requests came in as chat completions (`POST /v1/chat/completions`). Codex's came in as responses (`POST /v1/responses`). The same model sits behind both, with the same token counting. In the UI's expanded rows the client is `opencode` or `codex-tui`. The OPERATION column shows `chat` for both clients. The request path in the gateway log is what separates chat completions from Responses.

On this path A run the gateway log has six rows, all provider `ollama` and model `llama3.2:3b`. Three are OpenCode calls: 548/7 tokens in 9583ms, 6740/24 in 61174ms, and 2145/55 in 7901ms, each status 200. Three are Codex calls. The first ended as "client disconnected before response" after 29982ms, status error, with no token counts. Then 4818/78 in 52300ms and 524/144 in 12225ms, both status 200.

The same pattern works for the rest: Cursor, Continue, GitHub Copilot, Claude Desktop, Devin, and more. Each one has a page in the agentgateway docs, and **LLM → Client Setup** writes the settings for most of them. Base URL, model name, key. That's all any of them need.

That's the clients module: curl and the playground, the SDKs, Claude Code, Codex and OpenCode, all through one endpoint with one log. Next is 5.1, how guardrails work.

The docs pages this lesson follows: [Codex](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/codex/), [OpenCode](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/opencode/), and [LLM clients](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/).

## Code

```sh
# 1. Set the gateway credential both tools send (placeholder)
export AGENTGATEWAY_API_KEY=agentgateway-local

# 2. OpenCode: copy its config into the folder you run it in, then run a prompt
cp modules/04-clients/04-04-codex-and-opencode/lab/opencode.json .
opencode run "List the files in tools/ and say what each one does"

# 3. Codex (paths A and B): copy the profile, then start Codex with it
mkdir -p ~/.codex
cp modules/04-clients/04-04-codex-and-opencode/lab/codex-agentgateway.config.toml ~/.codex/agentgateway.config.toml
codex --profile agentgateway -m course-chat
```

```json
# lab/opencode.json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "agentgateway/course-chat",
  "provider": {
    "agentgateway": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "agentgateway",
      "options": {
        "baseURL": "http://localhost:4000/v1",
        "apiKey": "{env:AGENTGATEWAY_API_KEY}"
      },
      "models": {
        "course-chat": {
          "name": "course-chat"
        }
      }
    }
  }
}
```

```toml
# lab/codex-agentgateway.config.toml (copy to ~/.codex/agentgateway.config.toml)
# Codex profile for agentgateway. Copy to ~/.codex/agentgateway.config.toml and run:
#   codex --profile agentgateway -m course-chat
# Paths A and B only: Codex speaks the Responses API, which the Anthropic provider rejects.
model_provider = "agentgateway"

[model_providers.agentgateway]
name = "OpenAI via agentgateway"
base_url = "http://localhost:4000/v1"
wire_api = "responses"
env_key = "AGENTGATEWAY_API_KEY"
```

```yaml
# Start: the lesson 4.3 end config (Path A: Ollama)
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
# Start: Path B (OpenAI)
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
# Start: Path C (Anthropic). OpenCode works here; Codex does not (Responses requests get a 400).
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

```text
# What OpenCode and Codex sent through the gateway, as the gateway logged it (agctl-style log, Path A)
TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
2026-12-17 14:32:23  200     9583ms    ollama    llama3.2:3b  548/7           -     01a2857d-ca96-77f7-a447-514b3dd06b28
2026-12-17 14:33:15  200     61174ms   ollama    llama3.2:3b  6740/24         -     01a2857e-967f-7399-a528-1cbe8c0ed5ab
2026-12-17 14:33:23  200     7901ms    ollama    llama3.2:3b  2145/55         -     01a2857e-b5d9-7330-ad2a-776839988e28
2026-12-17 14:35:04  error   29982ms   ollama    llama3.2:3b  -               -     01a28580-417d-71a1-856b-ad34ecf72f63
2026-12-17 14:35:27  200     52300ms   ollama    llama3.2:3b  4818/78         -     01a28580-9888-7124-9040-77f6166c5bca
2026-12-17 14:35:39  200     12225ms   ollama    llama3.2:3b  524/144         -     01a28580-c86b-71b4-94bb-bd873246bb0b
```

Check your work:

```sh
modules/04-clients/04-04-codex-and-opencode/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/04-clients/04-04-codex-and-opencode/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/04-clients/04-04-codex-and-opencode/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [4.3 Claude Code through the gateway](/articles/2026-12-17-learn-agentgateway-4-3-claude-code/) · [video](https://youtu.be/iAX2OCJhERU)
- Next: [5.1 How guardrails work](/articles/2026-12-17-learn-agentgateway-5-1-how-guardrails-work/)
- Lab: [04-04-codex-and-opencode](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/04-clients/04-04-codex-and-opencode/lab)
- Codex: [Codex](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/codex/)
- OpenCode: [OpenCode](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/opencode/)
- All clients: [LLM clients](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
