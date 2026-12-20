---
title: "agentgateway 14.1: Two ways to run it"
date: 2026-12-20T16:34:00Z
draft: false
description: "Standalone and Kubernetes run the same agentgateway binary. What changes is who is in charge of the config."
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

You can already run agentgateway from a file on your laptop. Module 14 is the other way: Kubernetes. Same product. There are two homes, and what changes is who is in charge of the config.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/3LhaKq6bmrQ" title="agentgateway 14.1: Two ways to run it" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/3LhaKq6bmrQ).

## Two ways to run it

Everything before this still works. Config.yaml stays. Module 14 puts the gateway where a cluster can restart it, route to it, and upgrade it.

Standalone: you run the binary and you edit the file. Kubernetes: a controller watches Gateway API resources and writes the proxy configuration for you. The proxy process is the same binary either way.

Standalone stays the best way to learn the product, because you can open the file and see exactly what is loaded. Helm can also run that same file inside a Deployment. That is still standalone. There is no control plane. The chart just keeps the process running. From the lesson slide:

```yaml
gateways:
  default:
    port: 4000
```

Kubernetes mode is different. You apply a `Gateway` and an `HTTPRoute`. The controller programs a proxy pod from those objects. You do not hand-edit the generated config. Gateway API is the Kubernetes standard for listeners and routes. Agentgateway is a Gateway API implementation, plus its own resources for LLM and MCP backends.

| | Standalone | Kubernetes |
|---|---|---|
| Config | `config.yaml` | Gateway, HTTPRoute, AgentgatewayBackend |
| Process | You start it | A Deployment starts it |
| Change | Save the file | `kubectl apply`, then the controller |
| UI | On port 4000 | Port-forward, or an ingress |

The UI is still there. On a laptop you reach it with a port-forward.

The course is pinned to 1.8.1. 1.8 sends Bedrock traffic to Bedrock's own Anthropic and OpenAI-style endpoints. MCP skills can be discovered through the gateway. 1.8.0 shipped a CRD Helm chart that Flux could not apply. 1.8.1 fixes that chart. If you upgrade a real system, read the two behavior changes: Bedrock IAM is no longer only Converse, and request logs identify users from `jwt.email` before `jwt.sub`.

Learn the file first. Then let Kubernetes run it. Next video: a local cluster with Kind, and installing kubectl, Helm and Kind at the versions this course pins.

The docs pages this lesson follows: [Standalone Helm install](https://agentgateway.dev/docs/standalone/latest/setup/install/helm/) and [Kubernetes install](https://agentgateway.dev/docs/kubernetes/latest/quickstart/install/). The release is [v1.8.1](https://github.com/agentgateway/agentgateway/releases/tag/v1.8.1).

## Code

Lab 14.1 confirms the binary on your PATH is the release this module teaches. You do not need a cluster yet. The next lesson creates one.

From the repo root, confirm the pin and the binary agree:

```sh
. ./versions.env
echo "$AGENTGATEWAY_VERSION"
agentgateway --version
```

Expected: `AGENTGATEWAY_VERSION` is `v1.8.1`, and the JSON field `"version"` is `1.8.1`.

Read the version block once. You want `"build_target"` ending in `musl` on Linux or macOS. That is a static binary, the same one the Kubernetes images run.

The lab's check script, `lab/verify.sh`:

```sh
#!/usr/bin/env bash
# Lesson 14.1: the binary matches the pin in versions.env. No cluster yet.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl

info "agentgateway $AGENTGATEWAY_VERSION"
got="$(agentgateway --version 2>/dev/null | sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | head -1 || true)"
[[ "v${got#v}" == "$AGENTGATEWAY_VERSION" ]] && pass "agentgateway $AGENTGATEWAY_VERSION" || fail "agentgateway is '${got:-missing}', expected $AGENTGATEWAY_VERSION. Run tools/setup.sh"
finish
```

Check your work:

```sh
modules/14-kubernetes/14-01-two-ways/lab/verify.sh
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/14-kubernetes/14-01-two-ways/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/14-kubernetes/14-01-two-ways/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [6.7 Hybrid routing: local first, cloud as backup](/articles/2026-12-20-learn-agentgateway-6-7-hybrid/) · [video](https://youtu.be/0zUMJJ1Iy4E)
- Next: [14.2 A local cluster](/articles/2026-12-20-learn-agentgateway-14-2-local-cluster/)
- Standalone install: [Standalone Helm install](https://agentgateway.dev/docs/standalone/latest/setup/install/helm/)
- Kubernetes install: [Kubernetes install](https://agentgateway.dev/docs/kubernetes/latest/quickstart/install/)
- Release: [v1.8.1](https://github.com/agentgateway/agentgateway/releases/tag/v1.8.1)
- Lab: [14-01-two-ways](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/14-kubernetes/14-01-two-ways/lab)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
