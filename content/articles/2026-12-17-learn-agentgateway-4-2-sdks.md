---
title: "agentgateway 4.2: The OpenAI and Anthropic SDKs"
date: 2026-12-17T00:27:00Z
draft: false
description: "Point the OpenAI and Anthropic Python SDKs at course-chat by setting base_url to the gateway, and leave the lesson 3.2 config unchanged."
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

Most AI apps send requests through an SDK, OpenAI's or Anthropic's. This lesson points both at the gateway, on the lesson 3.2 config, and both ask for the same model, `course-chat`.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/K83dG9C-t0Q" title="agentgateway 4.2: The OpenAI and Anthropic SDKs" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/K83dG9C-t0Q).

## The OpenAI and Anthropic SDKs

Each SDK needs one setting changed, `base_url`, and the rest of the app stays as it is. In the OpenAI SDK, `base_url` is the gateway with `/v1` on the end, `http://localhost:4000/v1`. In the Anthropic SDK, `base_url` is the gateway, `http://localhost:4000`.

This lesson leaves the config alone. Use your lesson 3.2 config. On path A, Ollama, that is `name: "local/*"` with `transformation.model` stripping the `local/` prefix, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. The lab start files are those same lesson 3.2 configs, one per path.

Install the SDKs in a virtual environment at the repo root with `python3 -m venv .venv` and `.venv/bin/pip install openai anthropic`. This run used the openai 3.72.0 and anthropic 2.22.0 packages, against agentgateway v1.8.1 with Ollama `llama3.2:3b` and `COURSE_MODEL` set to `llama3.2:3b`.

[`clients/openai_chat.py`](/labs/learn-agentgateway/clients/openai_chat.py) is a normal OpenAI app. `base_url` comes from `GATEWAY_URL`, defaulting to `http://localhost:4000`, with `/v1` appended. `api_key` is the placeholder `not-a-provider-key`. The SDK requires a value, and the gateway holds the real key. The model name comes from `GATEWAY_MODEL`, defaulting to `course-chat`, the name the gateway already knows. Run `.venv/bin/python clients/openai_chat.py`. The client prints a one-sentence answer, then `[model: llama3.2:3b, 72 tokens]`.

`.venv/bin/python clients/openai_chat.py --stream` streams the same way it does against OpenAI directly. The words arrive as they are generated, and this run ends with `[71 tokens]`.

[`clients/anthropic_chat.py`](/labs/learn-agentgateway/clients/anthropic_chat.py) follows the same idea. `base_url` is the gateway, the model is `course-chat`, `api_key` is again `not-a-provider-key`, and `max_tokens` is 200. Run `.venv/bin/python clients/anthropic_chat.py`. The Anthropic SDK prints an answer, then `[model: llama3.2:3b, 37 tokens]`. On path A that request is Anthropic format, answered by Llama, and translated by the gateway, as in lesson 3.3. The same two clients work on the OpenAI and Anthropic paths too, because the gateway translates for whichever model is behind `course-chat`.

An existing app can use the gateway through environment variables, with the code left as it is. The OpenAI SDK reads `OPENAI_BASE_URL`. Set it to `http://localhost:4000/v1`. The Anthropic SDK reads `ANTHROPIC_BASE_URL`. Set it to `http://localhost:4000`. Node, Go, and the other SDKs have the same setting.

`agctl standalone logs` shows the requests from both SDKs in one log. On this run the three calls are provider `ollama`, model `llama3.2:3b`, status 200. The OpenAI call took 9241ms, tokens `36/36`. The streaming call took 3567ms, tokens `36/35`. The Anthropic call took 2886ms, tokens `36/36`.

So: point the SDK's base URL at the gateway, use a model name the gateway knows, and keep real keys out of the app. Next is 4.3, Claude Code through the gateway.

The docs pages this lesson follows: [OpenAI SDK](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/openai-sdk/) and [Messages API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/messages/).

## Chapters

- 0:00 Intro
- 0:13 One line changes
- 1:20 Environment variables
- 1:46 Recap and what's next

## Code

```yaml
# No config change: the lesson 3.2 end config (Path A: Ollama)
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

```python
# clients/openai_chat.py
"""Lesson 4.2: the OpenAI Python SDK, pointed at agentgateway.

    pip install openai
    python3 clients/openai_chat.py              # one answer
    python3 clients/openai_chat.py --stream     # streamed, token by token

The only change from a normal OpenAI app is base_url. The app holds no provider key:
the gateway has it.
"""
import os
import sys

from openai import OpenAI

client = OpenAI(
    base_url=os.environ.get("GATEWAY_URL", "http://localhost:4000") + "/v1",
    api_key="not-a-provider-key",  # the SDK needs a value; the gateway holds the real key
)
model = os.environ.get("GATEWAY_MODEL", "course-chat")
question = "In one sentence, what does an AI gateway do?"

if "--stream" in sys.argv:
    stream = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": question}],
        stream=True,
        stream_options={"include_usage": True},
    )
    for chunk in stream:
        if chunk.choices and chunk.choices[0].delta.content:
            print(chunk.choices[0].delta.content, end="", flush=True)
        if chunk.usage:
            print(f"\n[{chunk.usage.total_tokens} tokens]")
else:
    response = client.chat.completions.create(
        model=model,
        messages=[{"role": "user", "content": question}],
    )
    print(response.choices[0].message.content)
    print(f"[model: {response.model}, {response.usage.total_tokens} tokens]")
```

```python
# clients/anthropic_chat.py
"""Lesson 4.2: the Anthropic Python SDK, pointed at the same gateway and the same model.

    pip install anthropic
    python3 clients/anthropic_chat.py

The gateway translates the Anthropic Messages format for whatever model is behind
course-chat, so this works on all three paths.
"""
import os

import anthropic

client = anthropic.Anthropic(
    base_url=os.environ.get("GATEWAY_URL", "http://localhost:4000"),
    api_key="not-a-provider-key",  # the SDK needs a value; the gateway holds the real key
)
message = client.messages.create(
    model=os.environ.get("GATEWAY_MODEL", "course-chat"),
    max_tokens=200,
    messages=[{"role": "user", "content": "In one sentence, what does an AI gateway do?"}],
)
print(message.content[0].text)
print(f"[model: {message.model}, {message.usage.input_tokens + message.usage.output_tokens} tokens]")
```

```sh
# 1. Install the SDKs (repo root)
python3 -m venv .venv
.venv/bin/pip install openai anthropic

# 2. OpenAI SDK
.venv/bin/python clients/openai_chat.py
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b, openai 3.72.0):
# An AI gateway typically acts as an intermediary layer between external systems and an organization's AI infrastructure, providing a unified interface for integrating and accessing AI services, data, and models.
# [model: llama3.2:3b, 72 tokens]

# 3. OpenAI SDK, streaming
.venv/bin/python clients/openai_chat.py --stream
# An AI gateway acts as an intermediary between multiple AI systems, data sources, and applications, enabling seamless integration, data exchange, and coordination between different AI components and platforms.
# [71 tokens]

# 4. Anthropic SDK
.venv/bin/python clients/anthropic_chat.py
# real output (anthropic 2.22.0):
# An AI gateway acts as a centralized interface or mediator between various AI systems, applications, or data sources, enabling seamless communication, data exchange, and integration of different AI technologies.
# [model: llama3.2:3b, 37 tokens]

# 5. The requests from both SDKs, as the gateway logged them
agctl standalone logs
# TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
# 2026-12-17 08:20:01  200     9241ms    ollama    llama3.2:3b  36/36           -     01a28428-e347-75f7-aca9-d9cf945a6758
# 2026-12-17 08:20:06  200     3567ms    ollama    llama3.2:3b  36/35           -     01a28428-f3ba-72f7-b0e4-207806f433f5
# 2026-12-17 08:20:10  200     2886ms    ollama    llama3.2:3b  36/36           -     01a28429-038c-766e-a93e-0b085781c3be

# 6. Existing apps, no code change
# OPENAI_BASE_URL=http://localhost:4000/v1
# ANTHROPIC_BASE_URL=http://localhost:4000
```

```yaml
# ~/agw-course/config.yaml (unchanged from lesson 3.2, path A: Ollama)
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
modules/04-clients/04-02-sdks/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/04-clients/04-02-sdks/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/04-clients/04-02-sdks/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [4.1 curl, the Chat Playground and Client Setup](/articles/2026-12-16-learn-agentgateway-4-1-curl-and-playground/) · [video](https://youtu.be/UaCwiYaXqvM)
- Next: [4.3 Claude Code through the gateway](/articles/2026-12-17-learn-agentgateway-4-3-claude-code/)
- Lab: [04-02-sdks](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/04-clients/04-02-sdks/lab)
- OpenAI SDK: [OpenAI SDK](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/openai-sdk/)
- Messages API: [Messages API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/messages/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
