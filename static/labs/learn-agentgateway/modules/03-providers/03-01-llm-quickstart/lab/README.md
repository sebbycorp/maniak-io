# Lab 3.1: LLM quickstart

**Goal:** your model answers through the gateway, and the request is logged with its tokens.

Start from [`start/config.yaml`](start/config.yaml) (the end of Part I). Load your settings
with `set -a; source ~/learn-agentgateway/.env; set +a` before starting the gateway, and
keep the echo backend running.

## Steps

1. **See the problem first.** With the Part I config running:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"llama3.2:3b","messages":[{"role":"user","content":"hi"}]}'
   ```
   The echo backend answers (`"path": "/v1/chat/completions"`). A route with no match
   rules catches every request on the port, including LLM traffic.

2. **Scope the echo route** to `/echo`:
   ```yaml
   routes:
   - name: echo
     matches:
     - path:
         pathPrefix: /echo
     backends:
     - host: 127.0.0.1:8000
   ```

3. **Add your model** at the bottom of `config.yaml`. Use the block for your path:

   | Path | Block |
   |---|---|
   | A: Ollama | `llm:` / `models:` / `- name: "llama3.2:3b"` / `provider: ollama` |
   | B: OpenAI | `- name: "*"` / `provider: openAI` / `params: { apiKey: "$OPENAI_API_KEY" }` |
   | C: Anthropic | `- name: "*"` / `provider: anthropic` / `params: { apiKey: "$ANTHROPIC_API_KEY" }` |

   The full files are [`end/config.ollama.yaml`](end/config.ollama.yaml),
   [`end/config.openai.yaml`](end/config.openai.yaml) and
   [`end/config.anthropic.yaml`](end/config.anthropic.yaml).

   Keys are never written in the file. `"$OPENAI_API_KEY"` is read from the environment at startup.

4. Restart the gateway (with `.env` loaded) and send a request. Use your `COURSE_MODEL`:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d "{\"model\":\"$COURSE_MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"Reply with exactly: it works\"}]}" | jq
   ```
   You get `choices[0].message` and a `usage` block with `prompt_tokens`, `completion_tokens` and `total_tokens`.

5. Read the gateway log line: `route=internal/llm:request protocol=llm
   gen_ai.provider.name=... gen_ai.request.model=... gen_ai.usage.input_tokens=...`

6. Check it was stored:
   ```sh
   agctl standalone logs
   ```
   ```
   TIME                 STATUS  DURATION  PROVIDER  MODEL        TOKENS(IN/OUT)  COST  ID
   2026-10-28 22:55:23  200     ...       ollama    llama3.2:3b  12/3            -     ...
   ```

7. In the UI, open **LLM → Logs** and **LLM → Models**.

## Check your work

```sh
modules/03-providers/03-01-llm-quickstart/lab/verify.sh ~/agw-course/config.yaml
```
Stop your own gateway first. The check uses your path from `.env`.
