---
title: "agentgateway 14.6: An LLM route"
date: 2026-12-21T16:32:00Z
draft: false
description: "Send a chat completion through the same Gateway to Ollama on the host. A headless Service, an EndpointSlice, and an AgentgatewayBackend put the cluster in front of a model that is not a pod."
categories:
  - AI
  - Infrastructure
tags:
  - agentgateway
  - Learn agentgateway
  - LLM Gateway
  - MCP
  - A2A
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

The echo proved the proxy can forward HTTP. This lesson sends an LLM call through the same Gateway, to a model that is not inside the cluster.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/CMgP_J0m6Xw" title="agentgateway 14.6: An LLM route" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/CMgP_J0m6Xw).

## An LLM route

Lesson 14.5 attached an HTTPRoute to an echo Service. This lesson points a route at a model. The model is not a pod. On your laptop, `provider: ollama` means `localhost:11434`. Inside a pod, `localhost` is the pod. Ollama is still the process from the start of the course, running on the host. It has to listen on more than localhost, or the cluster node cannot open a connection.

```sh
export OLLAMA_HOST=0.0.0.0:11434
# restart `ollama serve` so it picks that up
ollama pull llama3.2:1b
```

Binding every interface (`0.0.0.0`) is right for this lab. On a shared machine, limit it to the cluster network and do not leave it open.

Kubernetes needs a name for that host: a headless Service named `ollama` (`ollama.agentgateway-system.svc.cluster.local`), and an `EndpointSlice` that stores the host IP and port `11434`. From a Kind pod, `127.0.0.1` is the pod, so the address pods can use is the Kind Docker network gateway:

```sh
ip="$(docker network inspect kind -f '{{ (index .IPAM.Config 0).Gateway }}')"
echo "$ip"
curl -sf "http://${ip}:11434/api/version"
```

You can read the EndpointSlice back with `kubectl get endpointslice -n agentgateway-system`.

Standalone has a shortcut named `ollama`. The Kubernetes `AgentgatewayBackend` API does not have that shortcut yet, so you declare `provider: openai`, the model you pulled (`llama3.2:1b`), the Service DNS name, port `11434`, and the path `/v1/chat/completions`. That path is Ollama's OpenAI-compatible API. The lab uses the small model `llama3.2:1b` so the cluster and the model fit on one machine.

The `HTTPRoute` still attaches to `agentgateway-proxy` via `parentRefs`. Its `backendRef` is not a Service: `group: agentgateway.dev` and `kind: AgentgatewayBackend` are required. Leave those out and Kubernetes looks for a Service named `ollama`, which has no pods, and the route fails `ResolvedRefs`.

The host Service, the EndpointSlice, the backend, and the route, `modules/14-kubernetes/manifests/ollama.yaml` (replace `OLLAMA_IP` and `OLLAMA_MODEL`):

```yaml
# Ollama runs on the host, outside the cluster. Replace OLLAMA_IP and the model
# name, then apply. The verify script fills these in from the Kind network and
# OLLAMA_MODEL_SMALL in versions.env.
apiVersion: v1
kind: Service
metadata:
  name: ollama
  namespace: agentgateway-system
spec:
  type: ClusterIP
  clusterIP: None
  ports:
  - port: 11434
    targetPort: 11434
    protocol: TCP
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: ollama
  namespace: agentgateway-system
  labels:
    kubernetes.io/service-name: ollama
addressType: IPv4
endpoints:
- addresses:
  - OLLAMA_IP
ports:
- port: 11434
  protocol: TCP
---
apiVersion: agentgateway.dev/v1alpha1
kind: AgentgatewayBackend
metadata:
  name: ollama
  namespace: agentgateway-system
spec:
  ai:
    provider:
      openai:
        model: OLLAMA_MODEL
      host: ollama.agentgateway-system.svc.cluster.local
      port: 11434
      path: /v1/chat/completions
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: ollama
  namespace: agentgateway-system
spec:
  parentRefs:
  - name: agentgateway-proxy
    namespace: agentgateway-system
  rules:
  - backendRefs:
    - name: ollama
      namespace: agentgateway-system
      group: agentgateway.dev
      kind: AgentgatewayBackend
```

Apply the manifest, confirm `Accepted: True` with `kubectl describe httproute ollama -n agentgateway-system`, then port-forward the proxy on local port `18082` and send one chat completion:

```sh
kubectl -n agentgateway-system port-forward svc/agentgateway-proxy 18082:80
curl -s http://127.0.0.1:18082/v1/chat/completions \
  -H 'content-type: application/json' \
  -d '{"model":"llama3.2:1b","messages":[{"role":"user","content":"Reply with one word: ready"}]}'
```

The check is HTTP 200 and `usage.total_tokens` greater than zero. The words in the reply are the model's. The lab grades the gateway, not the prose. A `503` here is almost always the wrong EndpointSlice IP, or Ollama still bound to localhost only.

Lab 14.6 wants a chat completion through the Gateway to reach Ollama on the host and return token usage. It requires the Gateway from lesson 14.4 and Ollama listening on `0.0.0.0:11434` with `llama3.2:1b` pulled.

One Gateway. A file on the laptop, and objects in the cluster, in front of one model. You can run either shape, and you know which object owns the config in each one. That wraps up Module 14 and the Learn agentgateway course.

The docs page this lesson follows: [Ollama](https://agentgateway.dev/docs/kubernetes/latest/llm/providers/ollama/).

## Code

Lab 14.6 wants a chat completion through the Gateway to reach Ollama on the host and return token usage. It requires the Gateway from lesson 14.4 and Ollama listening on `0.0.0.0:11434` with `llama3.2:1b` pulled.

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.6: chat completions through the Gateway reach Ollama on the host.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"
need jq

info "LLM route to Ollama ($OLLAMA_MODEL_SMALL)"
k8s_control_plane
host="$(k8s_host_ip)"
[[ -n "$host" ]] && pass "Kind host address is $host" || fail "could not read the Kind network gateway"
if ! curl -sf --max-time 3 "http://${host}:11434/api/version" >/dev/null; then
  echo "Ollama is not reachable at http://${host}:11434."
  echo "Restart it with OLLAMA_HOST=0.0.0.0:11434 so the cluster can open a connection."
  fail "Ollama is not reachable from the Kind network"
  finish
fi
pass "Ollama answered at ${host}:11434"

rendered="$WORK/ollama.yaml"
sed -e "s/OLLAMA_IP/${host}/" -e "s/OLLAMA_MODEL/${OLLAMA_MODEL_SMALL}/" \
  "$REPO_ROOT/modules/14-kubernetes/manifests/ollama.yaml" >"$rendered"
kubectl apply -f "$rendered"
k8s_wait_route ollama
pass "HTTPRoute ollama is accepted"

k8s_forward agentgateway-system svc/agentgateway-proxy 18082 80
body="$(curl -s --max-time 180 -w '\n%{http_code}' "http://127.0.0.1:18082/v1/chat/completions" \
  -H 'content-type: application/json' \
  -d "{\"model\":\"${OLLAMA_MODEL_SMALL}\",\"max_tokens\":40,\"messages\":[{\"role\":\"user\",\"content\":\"Reply with one word: ready\"}]}")"
code="${body##*$'\n'}"
resp="${body%$'\n'*}"
if [[ "$code" == 200 ]] && jq -e '.usage.total_tokens > 0' <<<"$resp" >/dev/null; then
  pass "chat completion returned $(jq -r '.usage.total_tokens' <<<"$resp") tokens"
else
  fail "HTTP $code: $(head -c 300 <<<"$resp")"
fi
finish
```

Check your work:

```sh
modules/14-kubernetes/14-06-llm-route/lab/verify.sh
```

The check writes a temporary manifest with the Kind host IP and uses local port 18082. It does not grade the model's words.

Expected: HTTPRoute `ollama` is accepted, and the chat completion returns HTTP 200 with `usage.total_tokens` greater than zero.

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-06-llm-route/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-06-llm-route/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [14.5 An HTTP route](/articles/2026-12-21-learn-agentgateway-14-5-http-route/) · [video](https://youtu.be/fKMOELYAcBY)
- Next: none (final lesson of the course)
- Ollama: [Ollama](https://agentgateway.dev/docs/kubernetes/latest/llm/providers/ollama/)
- Lab: [14-06-llm-route](/labs/learn-agentgateway/modules/14-kubernetes/14-06-llm-route/lab/README.md)
- Course repo: [maniak.io/labs/learn-agentgateway](/labs/learn-agentgateway/README.md)
