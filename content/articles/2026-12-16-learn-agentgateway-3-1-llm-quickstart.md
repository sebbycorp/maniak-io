---
title: "agentgateway 3.1: LLM quickstart: your model through the gateway"
date: 2026-12-16T00:17:00Z
draft: false
description: "Point the gateway at a language model, send the first chat completion through it, and see the request in the logs with the model name and token counts."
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

Part one left a gateway that routes HTTP, stores logs, and checks its own config. This lesson points that gateway at a language model, sends the first chat completion through it, and watches the request land in the logs with the model name and the token counts.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/BmDzBhmrG6w" title="agentgateway 3.1: LLM quickstart: your model through the gateway" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/BmDzBhmrG6w).

## Your model through the gateway

LLM traffic gets its own section in the config, called `llm`, with a list of models. Each model answers one question: when a request asks for this name, where does it go? `name` is what the client asks for. `provider` is where it goes: Ollama, OpenAI, Anthropic, and many more. `params` holds the details, like the API key.

An API key never goes in the file. You write a reference instead, `"$OPENAI_API_KEY"`, and the gateway reads the real value from the environment when it starts. Keys stay in `.env`. The config is safe to commit and to show on screen.

The echo route from Part one has no match rules, so it matches everything. A chat completion sent to `localhost:4000/v1/chat/completions` is answered by the echo backend: `"method": "POST"`, `"path": "/v1/chat/completions"`. Giving the echo route a path match (`pathPrefix: /echo`) frees every other path for the LLM section.

The model goes at the bottom of `config.yaml`. On path A, Ollama, that block is `name: "llama3.2:3b"` and `provider: ollama`. The Ollama provider already knows Ollama listens on localhost port 11434. Paths B and C differ only in that block. For OpenAI, `name: "*"` matches any model, `provider: openAI`, and `params.apiKey` is `"$OPENAI_API_KEY"`. For Anthropic, the same shape with `provider: anthropic` and `"$ANTHROPIC_API_KEY"`.

Restart the gateway with `.env` loaded and send a request. On agentgateway v1.8.1 with Ollama `llama3.2:3b`, the answer comes back through the gateway. `choices[0].message.content` is `it works`, and the `usage` block reports `prompt_tokens` 31, `completion_tokens` 3, and `total_tokens` 34.

The gateway log line shows `route=internal/llm:request`, `protocol=llm`, and the `gen_ai` fields: the operation (`chat`), the provider (`ollama`), the requested model and the model that answered (`llama3.2:3b`), and the input and output tokens (31 and 3). Those names follow the OpenTelemetry standard for AI traffic, so other tools understand them too.

Because the database was added in Part one, the request is stored. `agctl standalone logs` shows provider `ollama`, model `llama3.2:3b`, and tokens `31/3`. The cost column is empty for now. The cost module fills it in later. In the UI, the same request appears under **LLM → Logs**, and the configured model under **LLM → Models**. Models can be added from that page too. In file mode the UI writes them into `config.yaml`, the same way `agctl` did in lesson 2.6.

Four lines of YAML, and every request to your model now goes through a gateway that logs it, counts its tokens, and stores it. Next is 3.2, how model names are matched.

The docs pages this lesson follows: [LLM quickstart](https://agentgateway.dev/docs/standalone/latest/documentation/quickstart/llm/), [Ollama](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/ollama/), [OpenAI](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/openai/), and [Anthropic](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/anthropic/).

## Chapters

- 0:00 Intro
- 0:12 The llm section
- 0:35 Keys come from the environment
- 0:57 First, a problem
- 1:35 The three paths
- 2:51 Recap and what's next

## Code

```sh
# Load your settings first: set -a; source ~/learn-agentgateway/.env; set +a
# 1. See the problem: the Part I config, echo backend running
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"llama3.2:3b","messages":[{"role":"user","content":"hi"}]}'
# the echo backend answers: "method": "POST", "path": "/v1/chat/completions"
```

```yaml
# 2. Scope the echo route to /echo
routes:
- name: echo
  matches:
  - path:
      pathPrefix: /echo
  backends:
  - host: 127.0.0.1:8000

# 3. Add your model at the bottom of config.yaml (path A: Ollama; lab/end/config.ollama.yaml)
llm:
  models:
  - name: "llama3.2:3b"
    provider: ollama
```

```yaml
# Path B: OpenAI (lab/end/config.openai.yaml)
llm:
  models:
  - name: "*"
    provider: openAI
    params:
      apiKey: "$OPENAI_API_KEY"
```

```yaml
# Path C: Anthropic (lab/end/config.anthropic.yaml)
llm:
  models:
  - name: "*"
    provider: anthropic
    params:
      apiKey: "$ANTHROPIC_API_KEY"
```

```sh
# 4. Restart the gateway (with .env loaded) and send a request
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"llama3.2:3b","messages":[{"role":"user","content":"Reply with exactly: it works"}]}' | jq
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b):
# "choices": [ { "message": { "content": "it works", "role": "assistant" }, ... } ]
# "usage": { "prompt_tokens": 31, "completion_tokens": 3, "total_tokens": 34, ... }

# 5. The gateway log line (real):
# route=internal/llm:request ... protocol=llm gen_ai.operation.name=chat gen_ai.provider.name=ollama
# gen_ai.request.model=llama3.2:3b gen_ai.response.model=llama3.2:3b ... gen_ai.usage.input_tokens=31 gen_ai.usage.output_tokens=3

# 6. Stored in the database:
agctl standalone logs
# TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
# 2026-12-16 08:23:57  200     2738ms    ollama    llama3.2:3b  31/3            -     01a27f06-...

# 7. UI: http://localhost:4000/ui/llm/logs and http://localhost:4000/ui/llm/models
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
  - name: "llama3.2:3b"
    provider: ollama
```

Check your work:

```sh
modules/03-providers/03-01-llm-quickstart/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/03-providers/03-01-llm-quickstart/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/03-providers/03-01-llm-quickstart/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [2.6 Storage modes, validation and config_dump](/articles/2026-12-15-learn-agentgateway-2-6-storage-and-validation/) · [video](https://youtu.be/Vf3xsyWu2h4)
- Next: [3.2 How model names are matched](/articles/2026-12-16-learn-agentgateway-3-2-model-names/)
- Lab: [03-01-llm-quickstart](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/03-providers/03-01-llm-quickstart/lab)
- LLM quickstart: [LLM quickstart](https://agentgateway.dev/docs/standalone/latest/documentation/quickstart/llm/)
- Ollama: [Ollama provider](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/ollama/)
- OpenAI: [OpenAI provider](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/openai/)
- Anthropic: [Anthropic provider](https://agentgateway.dev/docs/standalone/latest/integrations/llm/providers/anthropic/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
