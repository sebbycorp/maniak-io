---
title: "agentgateway 14.5: An HTTP route"
date: 2026-12-21T13:26:00Z
draft: false
description: "An HTTPRoute is a rule attached to the Gateway, not another process. Point it at an echo Service, port-forward the proxy, and the echo body comes back through the gateway."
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

The proxy is running and it has nowhere to send a request. A route is a rule, not another process. You attach the rule to the Gateway you already created.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/fKMOELYAcBY" title="agentgateway 14.5: An HTTP route" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/fKMOELYAcBY).

## An HTTP route

Lesson 14.4 installed the control plane and applied one Gateway. This lesson attaches an HTTPRoute. Nothing new is a process. The echo app is a normal Deployment and Service. The HTTPRoute points the Gateway at that Service. If you delete the route, the traffic stops and the proxy pod stays. The gateway process and the routing rules are different objects.

A Service with one job. The container is agnhost, the image Kubernetes uses in its own tests. netexec answers on port 8080. The path `/echo` with a `msg` query returns that message. This checks that the proxy picked this backend, not a model.

The echo Deployment and Service, `modules/14-kubernetes/manifests/echo.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: echo
  namespace: agentgateway-system
spec:
  replicas: 1
  selector:
    matchLabels:
      app: echo
  template:
    metadata:
      labels:
        app: echo
    spec:
      containers:
      - name: echo
        image: registry.k8s.io/e2e-test-images/agnhost:2.53
        args: ["netexec", "--http-port=8080"]
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: echo
  namespace: agentgateway-system
spec:
  selector:
    app: echo
  ports:
  - name: http
    port: 8080
    targetPort: 8080
```

`parentRefs` attaches it. `parentRefs` names the Gateway, including its namespace. The rule matches the prefix `/echo` and sends that traffic to the Service port 8080. A request to `/` will not hit this rule.

The HTTPRoute, `modules/14-kubernetes/manifests/echo-route.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: echo
  namespace: agentgateway-system
spec:
  parentRefs:
  - name: agentgateway-proxy
    namespace: agentgateway-system
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /echo
    backendRefs:
    - name: echo
      port: 8080
```

One request through the proxy. Apply the echo manifests, then the route. Port-forward the proxy Service, port 80, to local port 18080. 8080 on the laptop is the slide preview, so the lab stays off it. curl the echo path. The body should contain the message you sent.

The terminal scene runs these commands from the repo root:

```sh
kubectl apply -f modules/14-kubernetes/manifests/echo.yaml
kubectl apply -f modules/14-kubernetes/manifests/echo-route.yaml
kubectl -n agentgateway-system port-forward svc/agentgateway-proxy 18080:80
curl -s "http://127.0.0.1:18080/echo?msg=learn-agentgateway"
```

If the body contains `learn-agentgateway`, the proxy forwarded the call. The echo pod wrote that word, not the gateway.

When it fails, read the route status.

| What you see | Look at |
|---|---|
| Connection refused | The port-forward, or the proxy pod |
| 404 | The path match. `/echo` is required |
| `ResolvedRefs` False | The Service name or port |

```sh
kubectl describe httproute echo -n agentgateway-system
```

Lab 14.5 wants a request to the proxy to come back from the echo Service. It requires the Gateway from lesson 14.4.

The proxy forwarded an ordinary HTTP call. No model was involved. Next: 14.6 An LLM route.

The docs page this lesson follows: [HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/).

## Code

Lab 14.5 wants a request to the proxy to come back from the echo Service. It requires the Gateway from lesson 14.4.

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.5: an HTTPRoute sends /echo to the in-cluster echo Service.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Echo behind the Gateway"
k8s_control_plane
kubectl apply -f "$REPO_ROOT/modules/14-kubernetes/manifests/echo.yaml"
kubectl apply -f "$REPO_ROOT/modules/14-kubernetes/manifests/echo-route.yaml"
kubectl -n agentgateway-system rollout status deploy/echo --timeout=180s
k8s_wait_route echo
pass "HTTPRoute echo is accepted"

k8s_forward agentgateway-system svc/agentgateway-proxy 18081 80
body="$(curl -s --max-time 20 "http://127.0.0.1:18081/echo?msg=learn-agentgateway" || true)"
[[ "$body" == *learn-agentgateway* ]] && pass "proxy returned the echo body" || fail "unexpected body: ${body:0:200}"
finish
```

Check your work:

```sh
modules/14-kubernetes/14-05-http-route/lab/verify.sh
```

The check uses local port 18081 so it can run while your own forward holds 18080.

Expected: HTTPRoute `echo` is accepted, and the proxy returns a body that contains `learn-agentgateway`.

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-05-http-route/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-05-http-route/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [14.4 The control plane](/articles/2026-12-20-learn-agentgateway-14-4-control-plane/) · [video](https://youtu.be/pnfvULqZm5c)
- Next: [14.6 An LLM route](/articles/2026-12-21-learn-agentgateway-14-6-llm-route/)
- HTTPRoute: [HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/)
- Lab: [14-05-http-route](/labs/learn-agentgateway/modules/14-kubernetes/14-05-http-route/lab/README.md)
- Course repo: [maniak.io/labs/learn-agentgateway](/labs/learn-agentgateway/README.md)
