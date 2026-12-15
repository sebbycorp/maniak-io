---
title: "agentgateway 0.2: Choose your model path"
date: 2026-12-15T00:02:00Z
draft: false
description: "Pick the model you will use for the whole learn agentgateway course: a local Llama in Ollama, OpenAI, or Anthropic, and confirm it answers."
categories:
  - AI
  - Infrastructure
tags:
  - agentgateway
  - Learn agentgateway
  - LLM Gateway
  - Ollama
  - OpenAI
  - Anthropic
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

Before agentgateway is in the picture, you need a model that answers. You pick one path and keep it for the whole course. In every later lab, only a small provider block changes between the three paths. The rest of the config stays the same.

I use path A on camera. If you are on B or C, the commands are below.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/pKYZ6CglhbA" title="agentgateway 0.2: Choose your model path" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/pKYZ6CglhbA).

## Three paths

| Path | Model | Needs | Cost |
|---|---|---|---|
| A: Local | `llama3.2:3b` in Ollama, about 2 GB | 8 GB of RAM or more | Free |
| B: OpenAI | A small model | `OPENAI_API_KEY` | A few cents for the course |
| C: Anthropic | A Haiku-class model | `ANTHROPIC_API_KEY` | A few cents for the course |

Take A if the machine has the RAM and you would rather not pay. Otherwise take B or C. On B or C, create the key in the provider console and set a monthly spend limit. Ten dollars is more than this course uses.

`llama3.2:3b` is three billion parameters. It is too small to write a novel. It is enough to test a gateway, and it can do tool calls, which later lessons need. `llama3.2:1b` is the smaller model the routing labs use, so easy questions can go to the small model and hard ones to the bigger one.

The test reply ends with a `usage` block: how many tokens went in and how many came out. The gateway uses that block later to work out cost.

The call in this lesson goes straight from your terminal to the model. That is the "before" picture. Lesson 1.1 is why that falls apart once you have more than one app.

## Code

Lab files: [modules/00-before-you-start/00-02-choose-your-path/lab](/labs/learn-agentgateway/modules/00-before-you-start/00-02-choose-your-path/lab/README.md). There is no gateway config in this lesson.

Path A. Install Ollama from [ollama.com/download](https://ollama.com/download), start it, then:

```sh
ollama --version
ollama pull llama3.2:3b
ollama pull llama3.2:1b
curl http://localhost:11434/v1/chat/completions \
  -H 'content-type: application/json' \
  -d '{"model":"llama3.2:3b","messages":[{"role":"user","content":"Say hello in five words"}]}'
```

Path B. In `.env`, set `COURSE_PROVIDER=openai`, `COURSE_MODEL` to a small model, and `OPENAI_API_KEY`. Lesson 0.3 creates that file. Then:

```sh
set -a; source .env; set +a
curl https://api.openai.com/v1/chat/completions \
  -H 'content-type: application/json' -H "authorization: Bearer $OPENAI_API_KEY" \
  -d "{\"model\":\"$COURSE_MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Say hello in five words\"}]}"
```

Path C. In `.env`, set `COURSE_PROVIDER=anthropic`, `COURSE_MODEL` to a Haiku-class model, and `ANTHROPIC_API_KEY`. Then:

```sh
set -a; source .env; set +a
curl https://api.anthropic.com/v1/messages \
  -H 'content-type: application/json' -H "x-api-key: $ANTHROPIC_API_KEY" -H 'anthropic-version: 2023-06-01' \
  -d "{\"model\":\"$COURSE_MODEL\",\"max_tokens\":50,\"messages\":[{\"role\":\"user\",\"content\":\"Say hello in five words\"}]}"
```

The key goes in `.env` only. Do not paste it into a config file or into a terminal you are recording.

Check your work with [verify.sh](/labs/learn-agentgateway/modules/00-before-you-start/00-02-choose-your-path/lab/verify.sh). It reads `COURSE_PROVIDER` from `.env` (path A is the default) and sends one test request. It prints PASS or FAIL.

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [0.1 Trailer](/articles/2026-12-15-learn-agentgateway-0-1-trailer/)
- Next: [0.3 Course toolkit](/articles/2026-12-15-learn-agentgateway-0-3-course-toolkit/)
