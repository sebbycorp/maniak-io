---
title: "agentgateway 14.4: The control plane"
date: 2026-12-21T01:30:00Z
draft: false
description: "A control plane watches Kubernetes objects and starts the proxy for you. Install Gateway API, the agentgateway CRDs, and the controller, then apply one Gateway."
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

This is the other product shape. A control plane watches Kubernetes objects and starts the proxy for you. Three installs, then one Gateway. You do not write a `config.yaml` in this lesson.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/pnfvULqZm5c" title="agentgateway 14.4: The control plane" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/pnfvULqZm5c).

## The control plane

Lesson 14.3 ran the standalone chart from a config file. This lesson installs the controller. A CRD is a custom resource definition. It teaches the API server a new kind of object. Install these, in this order: Gateway API CRDs, so the cluster understands `Gateway`; agentgateway CRDs, including `AgentgatewayBackend`; then the controller chart, which programs proxy pods. The Gateway API CRDs come first, or the API server does not know what a Gateway is.

The class is agentgateway. The Gateway object, `modules/14-kubernetes/manifests/gateway.yaml`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: agentgateway-proxy
  namespace: agentgateway-system
spec:
  gatewayClassName: agentgateway
  listeners:
  - protocol: HTTP
    port: 80
    name: http
    allowedRoutes:
      namespaces:
        from: All
```

`gatewayClassName: agentgateway` is what selects this controller. The listener is HTTP on port 80, and routes from any namespace are allowed (`allowedRoutes.namespaces.from: All`). That is the same example the install guide uses, so the lab matches the docs.

You apply a Gateway. It starts a proxy. Applying the Gateway does not start traffic by itself. The controller, which stays running in `agentgateway-system`, creates a proxy Deployment and a Service for that Gateway. The Service type is LoadBalancer. Kind will not hand you an external IP, so you port-forward, the same way the docs do for a laptop.

Install, then apply the Gateway. Gateway API v1.7.0 is the standard channel this course pins. Both Helm charts use `AGENTGATEWAY_VERSION`, which is v1.8.1. `--wait` on the controller returns when its pod is ready. The Gateway object comes after that, because the class has to exist.

The terminal scene runs these commands from the repo root:

```sh
. ./versions.env
kubectl apply --server-side --force-conflicts \
  -f https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml
helm upgrade -i agentgateway-crds oci://cr.agentgateway.dev/charts/agentgateway-crds \
  --namespace agentgateway-system --create-namespace --version "$AGENTGATEWAY_VERSION"
helm upgrade -i agentgateway oci://cr.agentgateway.dev/charts/agentgateway \
  --namespace agentgateway-system --version "$AGENTGATEWAY_VERSION" --wait
kubectl apply -f modules/14-kubernetes/manifests/gateway.yaml
kubectl get gateway -n agentgateway-system
```

Give the Gateway a few seconds. You want `Programmed` or `Accepted` True.

The CRD chart Flux can apply. 1.8.0 packaged CRDs Flux rejected. 1.8.1 ships those CRDs as compact JSON. Pin `--version` to `v1.8.1`. Do not install 1.8.0 to "try the chart". If you are putting this in GitOps, 1.8.1 is the first 1.8 chart to install, not a later cleanup.

Accepted, then Programmed.

```sh
kubectl get gateway -n agentgateway-system
```

`Programmed=True` means a proxy exists for that Gateway. `Accepted=True` means the class owns it. Either one still missing means read `kubectl describe gateway`. Do not guess.

Lab 14.4 wants Gateway API, the agentgateway CRDs and the controller installed, and `agentgateway-proxy` Accepted. It requires the Kind cluster from lesson 14.2. The standalone release from 14.3 can stay in `agw-standalone`.

The controller is running. It is not routing anywhere yet. Next: 14.5 An HTTP route.

The docs pages this lesson follows: [Install the control plane](https://agentgateway.dev/docs/kubernetes/latest/quickstart/install/) and [Gateway API](https://gateway-api.sigs.k8s.io/).

## Code

Lab 14.4 wants Gateway API, the agentgateway CRDs and the controller installed, and `agentgateway-proxy` Accepted. It requires the Kind cluster from lesson 14.2. The standalone release from 14.3 can stay in `agw-standalone`.

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.4: control plane is installed and the Gateway is accepted.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Control plane $AGENTGATEWAY_VERSION"
k8s_control_plane
pass "Gateway agentgateway-proxy is accepted"

class="$(kubectl get gatewayclass agentgateway -o jsonpath='{.spec.controllerName}' 2>/dev/null || true)"
[[ -n "$class" ]] && pass "GatewayClass agentgateway controller is $class" || fail "GatewayClass agentgateway is missing"
pods="$(kubectl get pods -n agentgateway-system --no-headers 2>/dev/null | awk '$3=="Running"{n++} END{print n+0}')"
[[ "$pods" -ge 1 ]] && pass "$pods pod(s) Running in agentgateway-system" || fail "no Running pod in agentgateway-system"
finish
```

Check your work:

```sh
modules/14-kubernetes/14-04-control-plane/lab/verify.sh
```

Expected: `agentgateway-proxy` is accepted, the `GatewayClass agentgateway` exists with its controller name, and at least one pod is Running in `agentgateway-system`.

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-04-control-plane/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-04-control-plane/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [14.3 Standalone on Kubernetes](/articles/2026-12-20-learn-agentgateway-14-3-standalone-helm/) · [video](https://youtu.be/XTm10Dwl_gA)
- Next: [14.5 An HTTP route](/articles/2026-12-21-learn-agentgateway-14-5-http-route/)
- Install the control plane: [Install the control plane](https://agentgateway.dev/docs/kubernetes/latest/quickstart/install/)
- Gateway API: [Gateway API](https://gateway-api.sigs.k8s.io/)
- Lab: [14-04-control-plane](/labs/learn-agentgateway/modules/14-kubernetes/14-04-control-plane/lab/README.md)
- Course repo: [maniak.io/labs/learn-agentgateway](/labs/learn-agentgateway/README.md)
