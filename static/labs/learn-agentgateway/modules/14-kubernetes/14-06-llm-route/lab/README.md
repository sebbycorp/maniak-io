# Lab 14.6: An LLM route

**Goal:** a chat completion through the Gateway reaches Ollama on the host and
returns token usage.

Requires the Gateway from lesson 14.4. Ollama must be running and must be reachable
from the cluster, not only from `127.0.0.1`.

## Steps

1. Listen on every interface and confirm the small model is pulled.

   ```sh
   export OLLAMA_HOST=0.0.0.0:11434
   # restart `ollama serve` so it picks that up
   ollama pull llama3.2:1b
   ```

2. Put the host address into the EndpointSlice. From Kind, the address pods can
   use is the Kind network gateway:

   ```sh
   ip="$(docker network inspect kind -f '{{ (index .IPAM.Config 0).Gateway }}')"
   echo "$ip"
   curl -sf "http://${ip}:11434/api/version"
   ```

   Expected: a JSON version. If this curl fails, the cluster cannot reach Ollama either.

3. Apply the backend. Replace the two placeholders in
   `modules/14-kubernetes/manifests/ollama.yaml`: `OLLAMA_IP` and `OLLAMA_MODEL`
   (`llama3.2:1b`).

   ```sh
   kubectl apply -f ollama.yaml
   kubectl describe httproute ollama -n agentgateway-system
   ```

   Expected: `Accepted` is `True`.

4. Call the model through the proxy.

   ```sh
   kubectl -n agentgateway-system port-forward svc/agentgateway-proxy 18082:80
   curl -s http://127.0.0.1:18082/v1/chat/completions \
     -H 'content-type: application/json' \
     -d '{"model":"llama3.2:1b","max_tokens":40,"messages":[{"role":"user","content":"Reply with one word: ready"}]}'
   ```

   Expected: HTTP 200 and `usage.total_tokens` greater than zero.

## Check your work

```sh
modules/14-kubernetes/14-06-llm-route/lab/verify.sh
```

The check writes a temporary manifest, uses local port **18082**, and does not grade
the model's words.
