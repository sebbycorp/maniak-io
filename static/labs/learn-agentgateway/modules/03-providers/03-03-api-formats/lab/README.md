# Lab 3.3: One endpoint, many API formats

**Goal:** the same model answers OpenAI chat, Anthropic Messages and OpenAI Responses
requests, with streaming. No config change: use your lesson 3.2 config.

## Steps

1. OpenAI chat completions:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Say hi"}]}' | jq '.choices[0].message'
   ```

2. Anthropic Messages, to the same model:
   ```sh
   curl -s localhost:4000/v1/messages -H 'content-type: application/json' \
     -d '{"model":"course-chat","max_tokens":100,"messages":[{"role":"user","content":"Say hi"}]}' | jq
   ```
   The answer is Anthropic-shaped: `"type": "message"`, a `content` array and `stop_reason`.

3. OpenAI Responses:
   ```sh
   curl -s localhost:4000/v1/responses -H 'content-type: application/json' \
     -d '{"model":"course-chat","input":"Say hi"}' | jq '.output[0].content[0].text'
   ```
   **Path C:** the Anthropic provider doesn't accept Responses requests. You get
   `400 unsupported conversion: from Responses to provider anthropic`. Use chat
   completions or messages instead.

4. Streaming:
   ```sh
   curl -sN localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","stream":true,"messages":[{"role":"user","content":"Count to five"}]}'
   ```
   One `data: {...}` line per chunk, then `data: [DONE]`.

5. `agctl standalone logs` shows every request with its tokens, whatever the format.

| Client sends | OpenAI or Ollama provider | Anthropic provider |
|---|---|---|
| `/v1/chat/completions` | chat completions | converted to `/v1/messages` and back |
| `/v1/messages` | converted to `/v1/responses` and back | messages |
| `/v1/responses` | responses | not supported (400) |

## Check your work

```sh
modules/03-providers/03-03-api-formats/lab/verify.sh ~/agw-course/config.yaml
```
