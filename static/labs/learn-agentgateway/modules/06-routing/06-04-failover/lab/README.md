# Lab 6.4: Failover

**Goal:** when the first-choice model fails, traffic moves to a backup.

## Steps

1. Add a model that can't be reached, standing in for a provider that's down, and a
   virtual model that fails over from it:
   ```yaml
     - name: broken
       visibility: internal
       provider: ollama
       params:
         model: "$COURSE_MODEL"
         baseUrl: http://localhost:11999/v1
       health:
         eviction:
           consecutiveFailures: 1
           duration: 30s
   ```
   ```yaml
     - name: resilient
       routing:
         failover:
           targets:
           - model: broken
             priority: 0
           - model: large
             priority: 1
   ```

2. Send three requests:
   ```sh
   for i in 1 2 3; do
     curl -s -o /dev/null -w '%{http_code}\n' localhost:4000/v1/chat/completions -H 'content-type: application/json' \
       -d '{"model":"resilient","messages":[{"role":"user","content":"hi"}]}'
   done
   ```
   ```
   503
   200
   200
   ```
   The first request discovers the outage and fails. `broken` is evicted for 30 seconds,
   and the next requests go to `large`.

3. Let the client retry. Wait 30 seconds, then use the OpenAI SDK from lesson 4.2, which
   retries a 503 twice by default:
   ```sh
   GATEWAY_MODEL=resilient .venv/bin/python clients/openai_chat.py
   ```
   The app gets its answer. The gateway log shows a 503 and then a 200.

> Retries can't be set in the simplified `llm:` section, so the client does them.

## Check your work

```sh
modules/06-routing/06-04-failover/lab/verify.sh ~/agw-course/config.yaml
```
