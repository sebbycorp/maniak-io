# Lab 5.2: Regex guards

**Goal:** reject credentials, mask email and card numbers, audit phone numbers, and mask
SSNs in answers. The guards go under `llm.policies.guardrails`, so they apply to every
model and work the same on all three paths.

Start from your lesson 4.3 config (or `start/config.<your path>.yaml`). The finished
files are in [`end/`](end/).

## Steps

1. Add the shared guardrails under `llm:`, above `models:`:
   ```yaml
     policies:
       guardrails:
         request:
         - regex:
             action: reject
             rules:
             - pattern: "(?i)(api[_-]?key|password|secret)\\s*[=:]\\s*\\S+"
             - pattern: "sk-[A-Za-z0-9_-]{16,}"
           rejection:
             status: 400
             headers:
               set:
                 content-type: application/json
             body: '{"error":{"message":"Request contains a credential","code":"credentials_detected"}}'
         - regex:
             action: mask
             rules:
             - builtin: email
             - builtin: creditCard
         - regex:
             action: audit
             rules:
             - builtin: phoneNumber
         response:
         - regex:
             action: mask
             rules:
             - builtin: ssn
             - builtin: email
   ```

2. A credential is rejected:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Debug this: api_key=abc123"}]}'
   ```
   ```json
   {"error":{"message":"Request contains a credential","code":"credentials_detected"}}
   ```

3. Email and card numbers are masked before the model sees them. Ask the model to repeat
   them, and the answer contains `<EMAIL_ADDRESS>` and `<CREDIT_CARD>`:
   ```sh
   curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d '{"model":"course-chat","messages":[{"role":"user","content":"Repeat exactly: mail bob@example.com, card 4111 1111 1111 1111"}]}' \
     | jq -r '.choices[0].message.content'
   ```
   `creditCard` checks the Luhn checksum, so random digits aren't masked.

4. A phone number passes, but the decision is recorded. See every guard's decision per request:
   ```sh
   sqlite3 data/agw.db "select http_status, error, json_extract(attributes_json, '$.\"agw.ai.guardrails\"') from request_logs order by started_at desc limit 4"
   ```
   ```
   200||[{"phase":"request","guard":"regex","action":"allow"},...,{"phase":"request","guard":"regex","action":"audit"},...]
   400|request rejected by regex guardrail|[{"phase":"request","guard":"regex","action":"reject"}]
   ```

5. Without a `rejection` block, a rejected request gets `403 The request was rejected due to inappropriate content`.

## Check your work

```sh
modules/05-guardrails/05-02-regex-guards/lab/verify.sh ~/agw-course/config.yaml
```
