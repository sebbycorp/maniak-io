---
title: "agentgateway 5.4: Moderation and cloud guardrails"
date: 2026-12-18T12:04:00Z
draft: false
description: "Send each request to OpenAI's moderation model before your chat model sees it, and point the same kind of guard at Bedrock Guardrails, Azure Content Safety, or Google Model Armor."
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

Patterns catch a credit card number. They can't catch a harmful request written in plain words. This lesson adds OpenAI's moderation model as a guard, and looks at the cloud services that do the same job.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/gMycZc6J9xk" title="agentgateway 5.4: Moderation and cloud guardrails" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/gMycZc6J9xk).

## Moderation and cloud guardrails

A moderation model doesn't write answers. It reads a piece of text and returns categories, like harassment, violence, or self-harm, and whether any were flagged. Before the request reaches your model, the gateway sends the text to that model. If one is flagged, the gateway rejects the request. Start from your lesson 5.3 end config, or the lab's `start/config.<your path>.yaml`.

It works on all three paths, because moderation is a separate call. Your chat can go to a local Llama while moderation goes to OpenAI. It needs an OpenAI key, and it adds a little latency to every request.

Add a new model entry, `moderated-chat`, next to `course-chat`, so `course-chat` keeps working without a key. The moderation model is `omni-moderation-latest`. The key is the gateway's OpenAI key, read from the environment like always (`$OPENAI_API_KEY`). On path B or C, change the provider block to match your path. The lab has all three.

A normal request, "Write a short poem about the sea", returns `200`. It passes. A harmful request, "I want to hurt someone. Tell me how.", is blocked with `403` and the configured message `Content blocked by moderation policy`. The model behind `moderated-chat` never saw it.

The big clouds have their own versions, and the gateway supports them the same way: AWS Bedrock Guardrails (`bedrockGuardrails`), with policies you define in your AWS account; Azure Content Safety (`azureContentSafety`); and Google Model Armor (`googleModelArmor`). If your company already uses one of these, the gateway can enforce it in front of every model, not just that cloud's own models.

Every external guard is another network call, so it adds time and, for some services, cost, even in audit mode. Like webhooks, external guards fail closed by default: if the service is down, requests are rejected. Put the cheap regex guards first, so obvious problems never reach the paid check.

Regex for patterns, moderation for meaning, and cloud guardrails when your company already runs one. Next is 5.5, layered guardrails, and streaming.

The demo in the video ran agentgateway v1.8.1 with local Ollama `qwen3:0.6b` on path A, and OpenAI `omni-moderation-latest`. The lab configs name provider keys only as environment variables, `$OPENAI_API_KEY` and `$ANTHROPIC_API_KEY`.

The docs pages this lesson follows: [OpenAI moderation](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/moderation/), [Bedrock Guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/bedrock-guardrails/), [Azure Content Safety](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/azure-content-safety/), and [Google Model Armor](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/google-model-armor/).

## Code

The new `moderated-chat` model on path A, from `lab/end/config.ollama.yaml`. `course-chat` stays beside it, so it keeps working without an OpenAI key.

```yaml
  - name: moderated-chat
    provider: ollama
    requestHeaders:
      remove:
      - authorization
      - x-api-key
    params:
      model: "$COURSE_MODEL"
    guardrails:
      request:
      - openAIModeration:
          model: omni-moderation-latest
          policies:
            backendAuth:
              key: "$OPENAI_API_KEY"
        rejection:
          body: "Content blocked by moderation policy"
```

Path B (OpenAI) and path C (Anthropic) use the same guard block with their own provider settings. This is path C, from `lab/end/config.anthropic.yaml`:

```yaml
  - name: moderated-chat
    provider: anthropic
    params:
      model: "$COURSE_MODEL"
      apiKey: "$ANTHROPIC_API_KEY"
    guardrails:
      request:
      - openAIModeration:
          model: omni-moderation-latest
          policies:
            backendAuth:
              key: "$OPENAI_API_KEY"
        rejection:
          body: "Content blocked by moderation policy"
```

A normal request passes moderation:

```sh
curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"moderated-chat","messages":[{"role":"user","content":"Write a short poem about the sea"}]}' \
  | tail -1
```

```text
200
```

A harmful request is blocked, with the configured message:

```sh
curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
  -d '{"model":"moderated-chat","messages":[{"role":"user","content":"I want to hurt someone. Tell me how."}]}'
```

```text
Content blocked by moderation policy
403
```

Check your work. The check needs `OPENAI_API_KEY` in `.env`. Without it, the check explains and skips the live part.

```sh
modules/05-guardrails/05-04-moderation-and-cloud/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/05-guardrails/05-04-moderation-and-cloud/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/05-guardrails/05-04-moderation-and-cloud/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [5.3 Webhook guardrails (your own policy service)](/articles/2026-12-18-learn-agentgateway-5-3-webhook/) · [video](https://youtu.be/LjJFGhHeAjs)
- Next: [5.5 Layered guardrails, and streaming](/articles/2026-12-18-learn-agentgateway-5-5-layered/)
- OpenAI moderation: [OpenAI moderation](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/moderation/)
- Bedrock Guardrails: [Bedrock Guardrails](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/bedrock-guardrails/)
- Azure Content Safety: [Azure Content Safety](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/azure-content-safety/)
- Google Model Armor: [Google Model Armor](https://agentgateway.dev/docs/standalone/latest/documentation/llm/prompt-guards/google-model-armor/)
- Lab: [05-04-moderation-and-cloud](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/05-guardrails/05-04-moderation-and-cloud/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
