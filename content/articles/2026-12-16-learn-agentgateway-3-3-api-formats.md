---
title: "agentgateway 3.3: One endpoint, many API formats"
date: 2026-12-16T00:21:00Z
draft: false
description: "Send chat completions, Anthropic messages, and OpenAI Responses through one gateway endpoint, including a streamed answer, with the lesson 3.2 config left unchanged."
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

Lesson 3.2 left one custom name, `course-chat`, in front of whichever model you picked. This lesson sends three API formats to that same endpoint, and the gateway answers in the shape each client asked for.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/O1L9gO6D63g" title="agentgateway 3.3: One endpoint, many API formats" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/O1L9gO6D63g).

## One endpoint, many API formats

Different AI tools speak different API formats. Some speak OpenAI's. Claude Code speaks Anthropic's. Newer tools use OpenAI's Responses API. One gateway endpoint answers all of them, whichever model is behind it.

Three formats show up most often. Chat completions, at `/v1/chat/completions`, is the OpenAI format almost every tool supports. Messages, at `/v1/messages`, is Anthropic's format, used by Claude Code and the Anthropic SDK. Responses, at `/v1/responses`, is OpenAI's newer format. The gateway recognizes each one by its exact path, and converts between them when the model behind it speaks a different one.

The lesson 3.2 config stays as it is. On path A, Ollama, that is `name: "local/*"` with `transformation.model` stripping the `local/` prefix, plus `name: course-chat` and `params.model: "$COURSE_MODEL"`. A chat completions request is OpenAI format in and OpenAI format out, so there is nothing to convert. On agentgateway v1.8.1 with Ollama `llama3.2:3b` and `COURSE_MODEL` set to `llama3.2:3b`, `jq '.choices[0].message'` prints `"content": "Hi! How can I help you today?"` and `"role": "assistant"`.

The same model, asked in the Anthropic format at `/v1/messages`, answers in the Anthropic shape: `"type": "message"`, a `content` array, and `"stop_reason": "end_turn"`. That answer comes from a Llama model running in Ollama. The gateway translated the request on the way in and the response on the way out. The captured body has `"id": "resp_647307"`, `"model": "llama3.2:3b"`, `input_tokens` 1, and `output_tokens` 3.

The Responses format works on this path too. A request to `/v1/responses` with `"input": "Say hi"` returns the text at `.output[0].content[0].text`: `"Hi! How can I help you today?"`.

What actually goes to the model depends on the provider. For OpenAI and Ollama, an Anthropic-style request is converted to the Responses API. For Anthropic, an OpenAI-style request is converted to Messages. Path C has one exception: the Responses format does not work with the Anthropic provider yet. The lab README records that error as `400 unsupported conversion: from Responses to provider anthropic`. On Anthropic, chat completions and messages cover nearly every tool. Paths B and C keep the lesson 3.2 configs, with `"$OPENAI_API_KEY"` or `"$ANTHROPIC_API_KEY"` and `"$COURSE_MODEL"`. The client picks the format it likes, and the gateway handles the rest.

| Client sends | OpenAI or Ollama provider | Anthropic provider |
|---|---|---|
| `/v1/chat/completions` | chat completions | converted to `/v1/messages` and back |
| `/v1/messages` | converted to `/v1/responses` and back | messages |
| `/v1/responses` | responses | not supported (400) |

Streaming adds `"stream": true`. The answer comes back as it is generated, one `data:` line per chunk, then `data: [DONE]`. That is SSE, server-sent events. The gateway passes each chunk through as it arrives, and still counts the tokens at the end. A "Count to five" stream on the same setup sends content chunks for `1`, `,`, `2`, and on through `5`, then a chunk with `"finish_reason": "stop"`, then a usage chunk with `prompt_tokens` 28, `completion_tokens` 14, and `total_tokens` 42, then `data: [DONE]`.

`agctl standalone logs` shows all of these requests, each with its tokens, whatever format it came in. On this run the four calls are provider `ollama`, model `llama3.2:3b`, status 200, and tokens `27/10`, `27/3`, `27/10`, and `28/14`.

Your tools can disagree and still share this endpoint. Claude Code can talk to a local Llama. An OpenAI SDK app can talk to Claude. You choose models for cost, speed, or privacy, and the tools stay as they are. The clients module uses exactly that. One endpoint, three formats, streaming included. Next is 3.4, many providers, one gateway.

The docs pages this lesson follows: [Using the API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/#using-the-api), [Messages API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/messages/), and [Responses API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/responses/).

## Chapters

- 0:00 Intro
- 0:16 Three formats
- 1:18 What goes upstream
- 2:15 Why this matters
- 2:33 Recap and what's next

## Code

```yaml
# The lesson 3.2 end config, unchanged (path A: Ollama; lab/start/config.ollama.yaml)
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
# 1. OpenAI chat completions: the format the model speaks natively
curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","messages":[{"role":"user","content":"Say hi"}]}' | jq '.choices[0].message'
# real output (agentgateway v1.8.1 + Ollama llama3.2:3b):
# {
#   "content": "Hi! How can I help you today?",
#   "role": "assistant"
# }

# 2. Anthropic Messages, to the same model: an Anthropic-shaped answer
curl -s localhost:4000/v1/messages -H 'content-type: application/json' \
  -d '{"model":"course-chat","max_tokens":100,"messages":[{"role":"user","content":"Say hi"}]}' | jq
# {
#   "id": "resp_647307",
#   "type": "message",
#   "role": "assistant",
#   "content": [
#     {
#       "type": "text",
#       "text": "Hi!"
#     }
#   ],
#   "model": "llama3.2:3b",
#   "stop_reason": "end_turn",
#   "stop_sequence": null,
#   "usage": {
#     "input_tokens": 1,
#     "output_tokens": 3,
#     "cache_read_input_tokens": 26,
#     "service_tier": "default"
#   }
# }

# 3. OpenAI Responses
curl -s localhost:4000/v1/responses -H 'content-type: application/json' \
  -d '{"model":"course-chat","input":"Say hi"}' | jq '.output[0].content[0].text'
# "Hi! How can I help you today?"
# Path C, from the lab README: the Anthropic provider does not accept Responses requests.
# 400 unsupported conversion: from Responses to provider anthropic

# 4. Streaming: one data: line per chunk, then data: [DONE]
curl -sN localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"course-chat","stream":true,"messages":[{"role":"user","content":"Count to five"}]}'
# data: {"id":"chatcmpl-282","object":"chat.completion.chunk",...,"choices":[{"index":0,"delta":{"role":"assistant","content":"1"},"finish_reason":null}]}
# data: {"id":"chatcmpl-282","object":"chat.completion.chunk",...,"choices":[{"index":0,"delta":{"content":","},"finish_reason":null}]}
# ... (content ",", " ", "2", ",", " ", "3", ",", " ", "4", ",", " ", "5") ...
# data: {"id":"chatcmpl-282",...,"choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}
# data: {"id":"chatcmpl-282",...,"choices":[],"usage":{"prompt_tokens":28,...,"completion_tokens":14,"total_tokens":42},...}
# data: [DONE]

# 5. Every request is logged, with its tokens, whatever the format
agctl standalone logs
# TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
# 2026-12-16 14:18:47  200     3166ms    ollama    llama3.2:3b  27/10           -     01a2804a-fbf6-77f0-baad-80d1f8801f4e
# 2026-12-16 14:18:47  200     265ms     ollama    llama3.2:3b  27/3            -     01a2804a-fd12-7292-b68d-a41a685cb14e
# 2026-12-16 14:18:48  200     866ms     ollama    llama3.2:3b  27/10           -     01a2804b-007f-7107-9c69-486426a058a1
# 2026-12-16 14:18:50  200     1295ms    ollama    llama3.2:3b  28/14           -     01a2804b-059b-743b-89af-8168caed0668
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
modules/03-providers/03-03-api-formats/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/03-providers/03-03-api-formats/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/03-providers/03-03-api-formats/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [3.2 How model names are matched](/articles/2026-12-16-learn-agentgateway-3-2-model-names/) · [video](https://youtu.be/rdMLTXiU5tk)
- Next: [3.4 Many providers, one gateway](/articles/2026-12-16-learn-agentgateway-3-4-many-providers/)
- Lab: [03-03-api-formats](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/03-providers/03-03-api-formats/lab)
- Using the API: [Using the API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/about/#using-the-api)
- Messages API: [Messages API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/messages/)
- Responses API: [Responses API](https://agentgateway.dev/docs/standalone/latest/documentation/llm/api-types/responses/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
