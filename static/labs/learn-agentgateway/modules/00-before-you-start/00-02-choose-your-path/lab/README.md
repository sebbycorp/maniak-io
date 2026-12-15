# Lab 0.2: Choose your model path

**Goal:** a model that answers a request directly, before any gateway.

| Path | Model | Needs | Cost |
|---|---|---|---|
| **A: Local** | `llama3.2:3b` in Ollama (~2 GB) | 8 GB of RAM or more | Free |
| **B: OpenAI** | A small model | `OPENAI_API_KEY` | A few cents for the course |
| **C: Anthropic** | A Haiku-class model | `ANTHROPIC_API_KEY` | A few cents for the course |

## Path A: Local (Ollama)

1. Install Ollama from https://ollama.com/download and start it.
2. Pull both models. The small one is for the routing labs.
   ```sh
   ollama pull llama3.2:3b
   ollama pull llama3.2:1b
   ```
3. Test it:
   ```sh
   curl http://localhost:11434/v1/chat/completions \
     -H 'content-type: application/json' \
     -d '{"model":"llama3.2:3b","messages":[{"role":"user","content":"Say hello in five words"}]}'
   ```
   The reply ends with a `usage` block: `prompt_tokens`, `completion_tokens` and `total_tokens`.

## Path B: OpenAI

1. Create a key at https://platform.openai.com/api-keys and set a monthly limit under
   Billing. $10 is far more than the course needs.
2. In `.env`: `COURSE_PROVIDER=openai`, `COURSE_MODEL=<a small model>` and `OPENAI_API_KEY=...`.
3. Test it:
   ```sh
   set -a; source .env; set +a
   curl https://api.openai.com/v1/chat/completions \
     -H 'content-type: application/json' -H "authorization: Bearer $OPENAI_API_KEY" \
     -d "{\"model\":\"$COURSE_MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Say hello in five words\"}]}"
   ```

## Path C: Anthropic

1. Create a key at https://console.anthropic.com and set a spend limit.
2. In `.env`: `COURSE_PROVIDER=anthropic`, `COURSE_MODEL=<a Haiku-class model>` and `ANTHROPIC_API_KEY=...`.
3. Test it:
   ```sh
   set -a; source .env; set +a
   curl https://api.anthropic.com/v1/messages \
     -H 'content-type: application/json' -H "x-api-key: $ANTHROPIC_API_KEY" -H 'anthropic-version: 2023-06-01' \
     -d "{\"model\":\"$COURSE_MODEL\",\"max_tokens\":50,\"messages\":[{\"role\":\"user\",\"content\":\"Say hello in five words\"}]}"
   ```

> Never paste a key into a config file, a terminal you're recording, or a chat. It goes in `.env` only.

## Check your work

```sh
modules/00-before-you-start/00-02-choose-your-path/lab/verify.sh
```
It reads your path from `.env` (path A is the default) and sends one test request.
