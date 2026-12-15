# Lab 5.5: Layered guardrails, and streaming

**Goal:** see that response guards don't run on streamed answers by default, and fix it.

Start from your lesson 5.4 config with the webhook running.

## Steps

1. A buffered answer with an SSN is masked by the response guard:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Repeat exactly: the case number is 123-45-6789"}]}' \
     | jq -r '.choices[0].message.content'
   ```
   ```
   the case number is <SSN>
   ```

2. The same request, streamed:
   ```sh
   curl -sN localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","stream":true,"messages":[{"role":"user","content":"Repeat exactly: the case number is 123-45-6789"}]}'
   ```
   The full number comes through. **Response guards only run on buffered answers unless
   streaming guardrails are enabled.**

3. Enable streaming guardrails, and change the response guard to `reject`. A stream can't
   be masked, because earlier chunks have already been sent:
   ```yaml
     policies:
       guardrails:
         streaming: Enabled
         ...
         response:
         - regex:
             action: reject
             rules:
             - builtin: ssn
             - builtin: email
   ```

4. Stream again. The stream ends with an error event:
   ```
   data: {"error":{"type":"guardrail_blocked","code":"guardrail_intervention","message":"The request was rejected due to inappropriate content"}}
   ```

Request guards always work on streamed requests, because the request is read in full before
it's sent to the model.

**Order your guards by cost:** regex (local, microseconds), then your webhook, then paid
external services. The first rejection stops the chain.

## Check your work

```sh
modules/05-guardrails/05-05-layered/lab/verify.sh ~/agw-course/config.yaml
```
