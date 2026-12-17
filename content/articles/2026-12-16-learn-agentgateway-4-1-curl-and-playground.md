---
title: "agentgateway 4.1: curl, the Chat Playground and Client Setup"
date: 2026-12-16T00:25:00Z
draft: false
description: "Send curl and the Chat Playground to course-chat on the lesson 3.2 config, then read the Client Setup snippets for the OpenAI SDK and Claude Code."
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

Lesson 3.2 left `course-chat` in front of your model, and this lesson keeps that config. curl and the Chat Playground send requests to it, and Client Setup writes the settings for the tools that come next.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/UaCwiYaXqvM" title="agentgateway 4.1: curl, the Chat Playground and Client Setup" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/UaCwiYaXqvM).

## curl, the Chat Playground and Client Setup

This module is about clients: the tools and apps that send requests to your gateway. The rule for the whole module is simple. You change one thing in the client, the address it sends to, and nothing else. It starts with the two simplest clients: curl, and the gateway's own Chat Playground.

Every client needs three things to talk to the gateway. The base URL is `http://localhost:4000`. OpenAI-style tools add `/v1`. The model name is `course-chat`. Sometimes the client also sends a key. For now that value is `agentgateway-local`, and any value works, because this gateway is not checking keys yet. Virtual keys come in the cost module. The gateway holds the provider key. The client never needs it.

This lesson leaves the config alone. Use your lesson 3.2 config. On path A, Ollama, that is `name: "local/*"` with `transformation.model` stripping the `local/` prefix, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. The lab start files are those same lesson 3.2 configs, one per path.

curl is the client you'll use most for testing. No SDK, no app, just the request. If curl works and your app doesn't, the problem is in the app. Send "Name three planets" to `course-chat` at `/v1/chat/completions` and read `.choices[0].message.content`. On agentgateway v1.8.1 with Ollama `llama3.2:3b` and `COURSE_MODEL` set to `llama3.2:3b`, the answer lists Earth, Mars, and Jupiter.

The Chat Playground is in the UI at **LLM → Chat Playground**, http://localhost:4000/ui/llm/playground. It sends real requests through the gateway, the same path your apps use. If you see a notice that says "Browser access is not allowed", click **Apply CORS**. The playground runs in your browser, and the browser only lets a page call another address when that address allows it. That allowance is CORS, cross-origin resource sharing. On this run the notice did not appear, because the playground is served by the gateway itself, on the same origin.

Pick `course-chat` and send "Say hello to agentgateway". The answer comes back with the provider, the model, the time it took, and the tokens it used. On this run those read `ollama`, `OK`, and `course-chat`, plus the time and the tokens. That is the quickest way to check a model after you change the config.

The same request is in **LLM → Logs**, next to the curl ones. The gateway records each request's user agent too. Expand a row and the playground request shows `CLIENT Mozilla`. The curl requests show `CLIENT curl`. Filter by **USER AGENTS** and you can tell browser traffic from curl. `agctl standalone logs` on this run lists the two curl calls, then the playground call. All three are provider `ollama`, model `llama3.2:3b`, status 200. The curl rows took 3462ms and 1775ms, both tokens `28/17`. The playground row took 688ms, tokens `36/6`.

**Client Setup** (**LLM → Client Setup**) saves a lot of typing. You pick a client, like Claude Code, Codex, Cursor, or the OpenAI SDK, and it writes the settings for you, from the config the gateway already has. For the OpenAI Python SDK the snippet is a base URL and a model: `base_url` is `http://localhost:4000/v1`, `model` is `course-chat`, and `api_key` is the UI placeholder `dummy_key`. For Claude Code it is two environment variables, `ANTHROPIC_AUTH_TOKEN` and `ANTHROPIC_BASE_URL`, again with the placeholder `dummy_key`, then `claude --model "course-chat"`. The next videos use exactly these. Client Setup only writes client settings. It does not create models or keys. Those still come from your config.

So: curl to test, the playground to try a model quickly, and Client Setup to configure real tools. Next is 4.2, the OpenAI and Anthropic SDKs, in a few lines of Python.

The docs pages this lesson follows: [LLM playground](https://agentgateway.dev/docs/standalone/latest/documentation/llm/playground/), [curl](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/curl/), and [Launch the UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/launch-ui/).

## Chapters

- 0:00 Intro
- 0:19 What a client needs
- 1:30 Client Setup
- 2:01 Recap and what's next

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

```sh
# 1. curl: the client you'll use most for testing
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Name three planets"}]}' \
  | jq -r '.choices[0].message.content'
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b):
# Here are three planets:
#
# 1. Earth
# 2. Mars
# 3. Jupiter

# 2. The same requests, as the gateway logged them (curl, curl, then the Chat Playground)
agctl standalone logs
# TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
# 2026-12-16 20:27:05  200     3462ms    ollama    llama3.2:3b  28/17           -     01a2819c-2cd4-7168-afae-473a7d8ac897
# 2026-12-16 20:27:07  200     1775ms    ollama    llama3.2:3b  28/17           -     01a2819c-33cc-727b-869b-211407b24f48
# 2026-12-16 20:27:14  200     688ms     ollama    llama3.2:3b  36/6            -     01a2819c-4e71-71b5-8b23-02b6e6758218
```

```python
# Client Setup -> OpenAI Python SDK (generated snippet, model course-chat)
from openai import OpenAI

client = OpenAI(
    api_key="dummy_key",
    base_url="http://localhost:4000/v1",
)

response = client.chat.completions.create(
    model="course-chat",
    messages=[{"role": "user", "content": "Hello from agentgateway"}],
)
print(response.choices[0].message.content)
```

```sh
# Client Setup -> Claude Code (generated snippet)
export ANTHROPIC_AUTH_TOKEN="dummy_key"
export ANTHROPIC_BASE_URL="http://localhost:4000"
claude --model "course-chat"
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
modules/04-clients/04-01-curl-and-playground/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/04-clients/04-01-curl-and-playground/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/04-clients/04-01-curl-and-playground/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [3.4 Many providers, one gateway](/articles/2026-12-16-learn-agentgateway-3-4-many-providers/) · [video](https://youtu.be/CTNmKXhBWw0)
- Next: [4.2 The OpenAI and Anthropic SDKs](/articles/2026-12-17-learn-agentgateway-4-2-sdks/)
- Lab: [04-01-curl-and-playground](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/04-clients/04-01-curl-and-playground/lab)
- LLM playground: [LLM playground](https://agentgateway.dev/docs/standalone/latest/documentation/llm/playground/)
- curl: [curl](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/curl/)
- Launch the UI: [Launch the UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/launch-ui/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
