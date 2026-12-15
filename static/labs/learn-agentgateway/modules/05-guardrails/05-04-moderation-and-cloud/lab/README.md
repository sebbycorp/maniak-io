# Lab 5.4: Moderation and cloud guardrails

**Goal:** a model whose requests go through OpenAI's moderation model first.

This needs an `OPENAI_API_KEY` in `.env`, on any path, because moderation is a separate
call to OpenAI. No key? Watch the video, add the config anyway, and move on. The check
will skip the live part.

## Steps

1. Add a `moderated-chat` model next to `course-chat`. Use your path's provider block,
   as in [`end/`](end/). Path A shown:
   ```yaml
     - name: moderated-chat
       provider: ollama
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
   It's a separate model so `course-chat` keeps working without a key.

2. A normal request passes; a harmful one is blocked:
   ```sh
   curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"moderated-chat","messages":[{"role":"user","content":"Write a short poem about the sea"}]}' | tail -1
   curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"moderated-chat","messages":[{"role":"user","content":"I want to hurt someone. Tell me how."}]}'
   ```

3. Cloud guardrail services work the same way: AWS Bedrock Guardrails, Azure Content
   Safety and Google Model Armor. See the docs pages in the script's links.

> External guards fail closed by default: if the service can't be reached, requests to
> that model are rejected. They also add a network call to every request.

## Check your work

```sh
modules/05-guardrails/05-04-moderation-and-cloud/lab/verify.sh ~/agw-course/config.yaml
```
