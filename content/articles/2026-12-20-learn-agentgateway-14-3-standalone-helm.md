---
title: "agentgateway 14.3: Standalone on Kubernetes"
date: 2026-12-20T22:39:00Z
draft: false
description: "The standalone Helm chart runs the same agentgateway binary on Kubernetes. Helm values are the config file, and the cluster keeps the pod running."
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

The first Kubernetes install is the one that should feel familiar. The standalone Helm chart, `agentgateway-standalone`, runs the same binary you already know, and your Helm values are the config file. Kubernetes keeps the pod running. You still own the YAML.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/XTm10Dwl_gA" title="agentgateway 14.3: Standalone on Kubernetes" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/XTm10Dwl_gA).

## Standalone on Kubernetes

Lesson 14.2 created the Kind cluster. This lesson puts the standalone gateway on it. This is not the control plane. The chart renders the config key into a ConfigMap and mounts that file into the pod at `/config`. Nothing in this chart watches a Gateway or an HTTPRoute. Use the standalone chart when Kubernetes should keep the process up and you still want a file.

Four objects, one proxy. Helm creates a Deployment (`agentgateway-standalone`, the proxy pod), a ConfigMap (`agentgateway-standalone-config`, the rendered `config.yaml`), a Service (`agentgateway-standalone`, port 80 to container port 4000) and a ServiceAccount (`agentgateway-standalone`). The chart defaults the Service to LoadBalancer. Kind never assigns an external address, and `helm --wait` would sit there until the timeout. The values file sets ClusterIP, and the lab port-forwards the admin port.

`values.yaml` is the config. The values file used by the lab, `modules/14-kubernetes/manifests/standalone-values.yaml`:

```yaml
gateway:
  service:
    type: ClusterIP
config:
  gateways:
    default:
      port: 4000
```

The only config in it is `config.gateways.default.port: 4000`. The chart copies `config` into the ConfigMap and does not invent a second config.

Readonly, on purpose. This lab does not install Postgres. The UI opens, and a save does not stick, because there is nowhere to store it. The rendered file says `storage.mode: file`, which means the file wins.

Install the pinned chart. The version flag is `AGENTGATEWAY_VERSION` (`v1.8.1`). The namespace is `agw-standalone`, not `agentgateway-system`, so the control plane's namespace stays free for the next lesson.

```sh
. ./versions.env
helm upgrade -i agentgateway-standalone \
  oci://cr.agentgateway.dev/charts/agentgateway-standalone \
  --namespace agw-standalone --create-namespace \
  --version "$AGENTGATEWAY_VERSION" \
  --set namespaceOverride=agw-standalone \
  -f modules/14-kubernetes/manifests/standalone-values.yaml \
  --wait
kubectl -n agw-standalone get pods
```

Wait until the pod is 1/1 Running. Then read the ConfigMap; you should see port 4000 and storage mode file:

```sh
kubectl get configmap agentgateway-standalone-config \
  -n agw-standalone -o jsonpath='{.data.config\.yaml}'
```

Port-forward the admin port. The admin UI is on container port 15000. Port-forward the Deployment, not the Service, because the Service does not publish 15000:

```sh
kubectl -n agw-standalone port-forward \
  deploy/agentgateway-standalone 15000:15000
```

Open http://localhost:15000/ui/. If your laptop's agentgateway is still on 15000, stop it first.

Lab 14.3 wants the standalone chart running in `agw-standalone`, with the rendered config listening on port 4000. It requires the Kind cluster from lesson 14.2.

Kubernetes is running the file. It is not programming the gateway. Next: 14.4 The control plane.

The docs page this lesson follows: [Standalone Helm](https://agentgateway.dev/docs/standalone/latest/setup/install/helm/).

## Code

Lab 14.3 wants the Kind cluster from lesson 14.2, the standalone chart running in `agw-standalone`, and a rendered config that listens on port 4000.

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.3: standalone Helm release is ready and its config listens on 4000.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Standalone chart $AGENTGATEWAY_VERSION"
k8s_standalone
kubectl -n agw-standalone rollout status deploy/agentgateway-standalone --timeout=180s
pass "agentgateway-standalone is rolled out"

cfg="$(kubectl get configmap agentgateway-standalone-config -n agw-standalone -o jsonpath='{.data.config\.yaml}')"
grep -q 'port: 4000' <<<"$cfg" && pass "rendered config listens on port 4000" || fail "rendered config has no port 4000: $cfg"
grep -q 'mode: file' <<<"$cfg" && pass "storage mode is file (readonly, no database)" || fail "expected storage.mode file"

info "Admin UI"
k8s_forward agw-standalone deploy/agentgateway-standalone 15150 15000
code="$(http_code http://127.0.0.1:15150/ui/)"
[[ "$code" == 200 ]] && pass "UI on the admin port returned $code" || fail "UI returned $code"
finish
```

Check your work:

```sh
modules/14-kubernetes/14-03-standalone-helm/lab/verify.sh
```

The check uses local port 15150 so it does not collide with a port-forward you already have on 15000.

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-03-standalone-helm/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-03-standalone-helm/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [14.2 A local cluster](/articles/2026-12-20-learn-agentgateway-14-2-local-cluster/) · [video](https://youtu.be/D3oMoSzzW3c)
- Next: [14.4 The control plane](/articles/2026-12-20-learn-agentgateway-14-4-control-plane/)
- Standalone Helm: [Standalone Helm](https://agentgateway.dev/docs/standalone/latest/setup/install/helm/)
- Lab: [14-03-standalone-helm](/labs/learn-agentgateway/modules/14-kubernetes/14-03-standalone-helm/lab/README.md)
- Course repo: [maniak.io/labs/learn-agentgateway](/labs/learn-agentgateway/README.md)
