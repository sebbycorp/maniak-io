---
title: "agentgateway 14.2: A local cluster"
date: 2026-12-20T19:37:00Z
draft: false
description: "Kind runs a real Kubernetes node in Docker on the same laptop. Install the pinned CLIs and create the learn-agw cluster."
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

Kubernetes lessons need a cluster, and this course does not use a cloud account. Kind (Kubernetes in Docker) runs a real Kubernetes node inside Docker, on the same laptop as the rest of the course.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/D3oMoSzzW3c" title="agentgateway 14.2: A local cluster" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/D3oMoSzzW3c).

## A local cluster

Lesson 14.1 confirmed the agentgateway binary. This lesson creates the cluster the later Kubernetes labs reuse. One container is the node. kubectl talks to it the same way it talks to any cluster, and when you are done you delete it.

Three CLIs, pinned. The Kubernetes track pins kubectl (`KUBECTL_VERSION`), helm (`HELM_VERSION`) and kind (`KIND_VERSION`). The versions live in `versions.env`. `tools/setup-k8s.sh` downloads those exact releases, checks the checksum, and is safe to run again.

Create it once, from the repo root:

```sh
tools/setup-k8s.sh
. ./versions.env
sed "s#KIND_NODE_IMAGE#${KIND_NODE_IMAGE}#" \
  modules/14-kubernetes/manifests/kind-config.yaml > /tmp/kind.yaml
kind create cluster --name "$KIND_CLUSTER" --config /tmp/kind.yaml
kubectl get nodes
```

The cluster name is `learn-agw`, from `KIND_CLUSTER`, and later labs reuse it. The node image is pinned by digest so a later Kind default cannot move you to an unsupported Kubernetes version. The config sets kube-proxy to nftables:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
networking:
  kubeProxyMode: nftables
nodes:
- role: control-plane
  image: KIND_NODE_IMAGE
```

The first create takes a minute because it pulls the node image. `kubectl get nodes` should show one node, Ready. The kubectl context is `kind-learn-agw`. If Docker is not running, Kind stops immediately. Start Docker and run the create again.

Do not point this at a real cluster. These labs create Namespaces, Helm releases and a Gateway. Before applying anything, run `kubectl config current-context`. It must say `kind-learn-agw`.

The cluster is up, and agentgateway is not in it yet. Next: 14.3 Standalone on Kubernetes.

The docs pages this lesson follows: [Kind quick start](https://kind.sigs.k8s.io/docs/user/quick-start/) and [Supported versions](https://agentgateway.dev/docs/kubernetes/latest/release-notes/versions/).

## Code

Lab 14.2 wants Docker running, the pinned CLIs installed, and a Kind cluster named `learn-agw` with one Ready node. The lab also prints the current context, which should be `kind-learn-agw`:

```sh
kubectl config current-context
```

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.2: Kind cluster learn-agw exists and its node is Ready.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Cluster $KIND_CLUSTER"
k8s_cluster
ctx="$(kubectl config current-context)"
[[ "$ctx" == "kind-${KIND_CLUSTER}" ]] && pass "context is $ctx" || fail "context is $ctx, expected kind-${KIND_CLUSTER}"
ready="$(kubectl get nodes --no-headers | awk '$2=="Ready"{n++} END{print n+0}')"
[[ "$ready" -ge 1 ]] && pass "$ready node(s) Ready" || fail "no Ready node. Run: kubectl get nodes"
finish
```

Check your work:

```sh
modules/14-kubernetes/14-02-local-cluster/lab/verify.sh
```

The check creates the cluster if you skipped creating it. It does not delete a cluster.

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-02-local-cluster/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-02-local-cluster/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [14.1 Two ways to run it](/articles/2026-12-20-learn-agentgateway-14-1-two-ways/) · [video](https://youtu.be/3LhaKq6bmrQ)
- Next: [14.3 Standalone on Kubernetes](/articles/2026-12-20-learn-agentgateway-14-3-standalone-helm/)
- Kind quick start: [Kind quick start](https://kind.sigs.k8s.io/docs/user/quick-start/)
- Supported versions: [Supported versions](https://agentgateway.dev/docs/kubernetes/latest/release-notes/versions/)
- Lab: [14-02-local-cluster](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/14-kubernetes/14-02-local-cluster/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
