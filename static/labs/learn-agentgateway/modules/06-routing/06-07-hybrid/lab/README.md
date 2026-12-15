# Lab 6.7: Hybrid routing (optional)

**Goal:** the local model serves traffic, and a cloud model takes over when it's down.

You need Ollama running plus `OPENAI_API_KEY` and `OPENAI_MODEL`, or `ANTHROPIC_API_KEY`
and `ANTHROPIC_MODEL`, in `.env`. Only have one path? Skip this lab.

## Steps

1. Add a local model, the cloud models, and the virtual models. The full file is
   [`end/config.yaml`](end/config.yaml):
   ```yaml
     - name: local-llama
       visibility: internal
       provider: ollama
       params:
         model: llama3.2:3b
     - name: cloud-openai
       visibility: internal
       provider: openAI
       params:
         model: "$OPENAI_MODEL"
         apiKey: "$OPENAI_API_KEY"
   ```
   ```yaml
     - name: hybrid
       routing:
         failover:
           targets:
           - model: local-llama
             priority: 0
           - model: cloud-openai
             priority: 1
   ```
   With Anthropic, use `hybrid-claude` instead. It fails over to `cloud-anthropic`.

2. Send a request to `hybrid`. Llama answers.

3. Quit Ollama and send it a few more times. The first request fails. After that, the
   cloud model answers. While Ollama stays down, the gateway re-checks it from time to
   time, and the request that does the checking fails too. The wait grows each time.

4. Start Ollama again. Traffic goes back to local at the next check. **LLM → Logs** shows
   the provider switching.

## Check your work

```sh
modules/06-routing/06-07-hybrid/lab/verify.sh ~/agw-course/config.yaml
```
