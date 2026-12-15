# Lab 6.6: Callout routing

**Goal:** your own service picks the model for every request.

[`router.py`](router.py) sends short questions to `small`, and long prompts or code to
`large`.

## Steps

1. Start the router in a second terminal:
   ```sh
   python3 modules/06-routing/06-06-callout/lab/router.py
   ```

2. Add a virtual model:
   ```yaml
     - name: auto
       routing:
         callout:
           host: http://127.0.0.1:8200/route
           body: '{"messages": llmRequest.messages}'
           transformation:
             model: callout.body.model
           failureMode:
             fallback: small
   ```
   The gateway sends the messages to the router, reads `{"model": "..."}` from the answer,
   and uses that model. If the router can't be reached, it uses `small`.

3. Try a short question and a code question, and watch the router's terminal:
   ```sh
   ask() { curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
     -d "{\"model\":\"auto\",\"messages\":[{\"role\":\"user\",\"content\":\"$1\"}]}" | jq -r .model; }
   ask "What is the capital of France?"
   ask "Explain this: def add(a, b): return a + b"
   ```

4. Stop the router and ask again. The fallback, `small`, answers. Without `failureMode`,
   the gateway returns 503 with the code `virtual_model_callout_failed`.

## Check your work

```sh
modules/06-routing/06-06-callout/lab/verify.sh ~/agw-course/config.yaml
```
The check starts and stops its own router on port 8200, so stop yours first.
