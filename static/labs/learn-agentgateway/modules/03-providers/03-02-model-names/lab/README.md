# Lab 3.2: How model names are matched

**Goal:** a prefix pattern, a custom model name, and a look at `/v1/models`.

Start from your lesson 3.1 config (or `start/config.<your path>.yaml`).

## Steps

1. Replace the `llm:` block. Path A shown; the files for B and C are in `end/`.
   ```yaml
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
   | Path | Prefix | Provider block |
   |---|---|---|
   | A | `local/*` | `provider: ollama` |
   | B | `openai/*` | `provider: openAI` plus `apiKey: "$OPENAI_API_KEY"` |
   | C | `anthropic/*` | `provider: anthropic` plus `apiKey: "$ANTHROPIC_API_KEY"` |

2. Try the prefix. The answer's `model` has no prefix, because the transformation removed it:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"local/llama3.2:3b","messages":[{"role":"user","content":"hi"}]}' | jq .model
   ```

3. Try the custom name. Apps only ever see `course-chat`:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"hi"}]}' | jq .model
   ```

4. List the models. The gateway answers from your config without calling the provider:
   ```sh
   curl -s localhost:4000/v1/models | jq '.data[].id'
   ```
   ```
   "course-chat"
   "local/*"
   ```

5. Ask for a model you didn't configure:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"gpt-4o","messages":[{"role":"user","content":"hi"}]}'
   ```
   ```json
   {"error":{"message":"Model not found","type":"invalid_request_error","code":"model_not_found"}}
   ```

## Check your work

```sh
modules/03-providers/03-02-model-names/lab/verify.sh ~/agw-course/config.yaml
```
