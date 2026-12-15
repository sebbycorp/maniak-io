# Lab 5.3: Webhook guardrails

**Goal:** your own policy service decides on every request and answer.

Start from your lesson 5.2 config. [`policy_webhook.py`](policy_webhook.py) is the
webhook: under a hundred lines of standard-library Python.

## The contract

| agentgateway sends | Your service returns |
|---|---|
| `POST /request` with `{"body": {"messages": [...]}}` | `{"action": {}}` to pass |
| `POST /response` with `{"body": {"choices": [...]}}` | `{"action": {"body": {...}}}` to mask (replacement content) |
| | `{"action": {"status_code": 451, "body": "..."}}` to reject |

The example policies: questions about a competitor (AcmeAI, Globex) are rejected with
451, "Project Falcon" is masked to "[internal project]", and answers containing
CONFIDENTIAL are rejected with 403.

## Steps

1. Start the webhook in a second terminal:
   ```sh
   python3 modules/05-guardrails/05-03-webhook/lab/policy_webhook.py
   ```

2. Add it to the end of both guard lists (see [`end/`](end/)):
   ```yaml
         - webhook:
             target:
               host: localhost:8100
   ```

3. Try each policy and watch the webhook's terminal:
   ```sh
   # 451, rejected by the webhook
   curl -s -w '\n%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"How do you compare to AcmeAI?"}]}'
   # the model only sees "[internal project]"
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Write one line about the status of Project Falcon"}]}' | jq -r '.choices[0].message.content'
   ```

4. Stop the webhook (Ctrl+C) and send any request: `503 failed to process LLM request`.
   The gateway log says `failed to call prompt guard webhook`. That's **fail closed**,
   the default.

5. To let requests through when the webhook is down, set `failureMode` **inside** the
   `webhook` block:
   ```yaml
         - webhook:
             target:
               host: localhost:8100
             failureMode: failOpen
   ```
   Put it beside `webhook:` instead, and `--validate-only` reports `unknown field failureMode`.

## Check your work

```sh
modules/05-guardrails/05-03-webhook/lab/verify.sh ~/agw-course/config.yaml
```
The check starts its own copy of the webhook on port 8100, so stop yours first.
