# Lab 3.4: Many providers, one gateway (optional)

**Goal:** two providers behind one endpoint, in one log.

You need two of: Ollama running, `OPENAI_API_KEY` + `OPENAI_MODEL`, or `ANTHROPIC_API_KEY`
+ `ANTHROPIC_MODEL` in `.env`. Only have one? Skip this lab. Nothing later depends on it
except lesson 6.7.

## Steps

1. Add a prefix entry for the second provider next to your existing ones. All three are in
   [`end/config.yaml`](end/config.yaml):
   ```yaml
     - name: "openai/*"
       provider: openAI
       params:
         apiKey: "$OPENAI_API_KEY"
       transformation:
         model: llmRequest.model.stripPrefix("openai/")
   ```

2. Restart the gateway **with `.env` loaded**. Every variable the config references must
   exist. Empty is fine, but a missing one stops the gateway:
   ```
   Error: error looking key 'ANTHROPIC_API_KEY' up: environment variable not found
   ```

3. List the models and their providers:
   ```sh
   curl -s localhost:4000/v1/models | jq '.data[] | {id, owned_by}'
   ```

4. Send the same prompt to each provider:
   ```sh
   for m in local/llama3.2:3b "openai/$OPENAI_MODEL"; do
     curl -s localhost:4000/v1/chat/completions -H 'content-type: application/json' \
       -d "{\"model\":\"$m\",\"messages\":[{\"role\":\"user\",\"content\":\"Name one planet\"}]}" | jq -r .choices[0].message.content
   done
   ```

5. `agctl standalone logs` shows both providers in one log. In the UI, filter
   **LLM → Logs** by provider.

## Check your work

```sh
modules/03-providers/03-04-many-providers/lab/verify.sh ~/agw-course/config.yaml
```
It tells you if fewer than two providers are ready, and exits without failing.
