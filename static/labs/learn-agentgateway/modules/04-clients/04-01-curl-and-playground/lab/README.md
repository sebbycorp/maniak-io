# Lab 4.1: curl, the Chat Playground and Client Setup

**Goal:** send requests from curl and from the UI, and let Client Setup write client settings.
No config change: use your lesson 3.2 config (or `start/config.<your path>.yaml`).

## Steps

1. curl:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Name three planets"}]}' \
     | jq -r '.choices[0].message.content'
   ```

2. Open **LLM → Chat Playground** at http://localhost:4000/ui/llm/playground.
   - If you see **Browser access is not allowed**, click **Apply CORS**.
   - Pick `course-chat`, send "Say hello to agentgateway", and read the provider,
     model, latency and tokens under the answer.

3. Open **LLM → Logs**. The playground's request is there with the curl one.

4. Open **LLM → Client Setup**. Pick the OpenAI SDK, then Claude Code, and look at the
   settings it generates. You'll use them in the next two labs.

## Check your work

```sh
modules/04-clients/04-01-curl-and-playground/lab/verify.sh ~/agw-course/config.yaml
```
