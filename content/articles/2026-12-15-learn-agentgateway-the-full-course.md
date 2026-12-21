---
title: "Learn agentgateway: the full course"
date: 2026-12-21T16:33:00Z
draft: false
description: "Index for the learn agentgateway course: 40 lessons on the open-source gateway for LLM, MCP, and A2A traffic, the YouTube playlist, and the lab files."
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

This is the index for the learn agentgateway course. agentgateway is the open-source gateway for AI traffic: LLM calls, MCP tool calls, and agent-to-agent calls. Each published lesson links the YouTube video and the notes on this site.

The labs are pinned to agentgateway v1.8.1, released 1 December 2026. Skip 1.8.0. Its CRD chart could not be applied by Flux. You pick one model in [lesson 0.2](/articles/2026-12-15-learn-agentgateway-0-2-choose-your-model-path/) and then grow a single `config.yaml`.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/videoseries?list=PLSxdTEH2pJY4" title="Learn agentgateway playlist" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4).

## How the 40 lessons are laid out

Modules 0 through 6 are the standalone binary. One process, one config file, no cluster. Module 14 is the same gateway on Kubernetes. The trailer also walks MCP, agent-to-agent, and a capstone. Those modules are on the outline. They are not in this set of 40.

| Modules | What you have at the end |
|---|---|
| 0 Before you start, 1 Foundations, 2 Install and first run | The binary, your own config, the UI, and a local database |
| 3 Providers, 4 Clients, 5 Guardrails, 6 Routing | One LLM endpoint, with more than one provider, a few clients, guardrails, and routing |
| 14 Kubernetes | A kind cluster, the standalone Helm chart, the control plane, an HTTP route, and an LLM route |

You need a laptop. macOS or Linux, or Windows through WSL2. With 8 GB of RAM or more you can use Llama 3.2 in Ollama and pay nothing. Otherwise use an OpenAI or Anthropic key, on a small model, and set a spend limit. On those models the course costs a few cents.

| Path | Model | Needs | Cost |
|---|---|---|---|
| A: Local | `llama3.2:3b` in Ollama | 8 GB of RAM or more | Free |
| B: OpenAI | A small model | `OPENAI_API_KEY` | A few cents |
| C: Anthropic | A Haiku-class model | `ANTHROPIC_API_KEY` | A few cents |

In the later labs, only the provider block changes between the three paths.

## Lessons

All 40 lessons are published. Each row links the video and the notes. The course is complete.

### Module 0 · Before you start

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 0.1 Trailer (what we're building) | [watch](https://youtu.be/-AKMiMi-aX8) | [notes](/articles/2026-12-15-learn-agentgateway-0-1-trailer/) | no lab |
| 0.2 Choose your model path | [watch](https://youtu.be/pKYZ6CglhbA) | [notes](/articles/2026-12-15-learn-agentgateway-0-2-choose-your-model-path/) | [lab](/labs/learn-agentgateway/modules/00-before-you-start/00-02-choose-your-path/lab/README.md) |
| 0.3 Course toolkit | [watch](https://youtu.be/hy4yvLCN_FM) | [notes](/articles/2026-12-15-learn-agentgateway-0-3-course-toolkit/) | [lab](/labs/learn-agentgateway/modules/00-before-you-start/00-03-toolkit/lab/README.md) |

### Module 1 · Foundations

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 1.1 Why AI traffic needs its own gateway | [watch](https://youtu.be/S-WfiZ6jG0M) | [notes](/articles/2026-12-15-learn-agentgateway-1-1-why-ai-traffic-needs-its-own-gateway/) | no lab |
| 1.2 What agentgateway solves | [watch](https://youtu.be/whdHDhrr9MM) | [notes](/articles/2026-12-15-learn-agentgateway-1-2-what-agentgateway-solves/) | no lab |
| 1.3 Why it's built in Rust | [watch](https://youtu.be/cd_Nv9CFF4E) | [notes](/articles/2026-12-15-learn-agentgateway-1-3-why-its-built-in-rust/) | no lab |
| 1.4 Architecture tour | [watch](https://youtu.be/9RgMljHcRAA) | [notes](/articles/2026-12-15-learn-agentgateway-1-4-architecture-tour/) | no lab |
| 1.5 Four kinds of traffic | [watch](https://youtu.be/4sqwGNWLv_s) | [notes](/articles/2026-12-15-learn-agentgateway-1-5-four-kinds-of-traffic/) | no lab |

### Module 2 · Install and first run

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 2.1 Install the binary | [watch](https://youtu.be/YgrG0Q_7pk0) | [notes](/articles/2026-12-15-learn-agentgateway-2-1-install-the-binary/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-01-install/lab/README.md) |
| 2.2 Zero-config start | [watch](https://youtu.be/V7Q7lUXJuIs) | [notes](/articles/2026-12-15-learn-agentgateway-2-2-zero-config-start/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-02-zero-config/lab/README.md) |
| 2.3 Your first config.yaml | [watch](https://youtu.be/Y4jYfmUpJbc) | [notes](/articles/2026-12-15-learn-agentgateway-2-3-your-first-config-yaml/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-03-first-config/lab/README.md) |
| 2.4 The UI tour | [watch](https://youtu.be/8VKIuLNZEmU) | [notes](/articles/2026-12-15-learn-agentgateway-2-4-the-ui-tour/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-04-ui-tour/lab/README.md) |
| 2.5 The local database | [watch](https://youtu.be/g2V0LYi3-0g) | [notes](/articles/2026-12-15-learn-agentgateway-2-5-the-local-database/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-05-local-database/lab/README.md) |
| 2.6 Storage modes, validation, and config_dump | [watch](https://youtu.be/Vf3xsyWu2h4) | [notes](/articles/2026-12-15-learn-agentgateway-2-6-storage-and-validation/) | [lab](/labs/learn-agentgateway/modules/02-install-and-first-run/02-06-storage-and-validation/lab/README.md) |

### Module 3 · Providers

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 3.1 LLM quickstart | [watch](https://youtu.be/BmDzBhmrG6w) | [notes](/articles/2026-12-16-learn-agentgateway-3-1-llm-quickstart/) | [lab](/labs/learn-agentgateway/modules/03-providers/03-01-llm-quickstart/lab/README.md) |
| 3.2 How model names are matched | [watch](https://youtu.be/rdMLTXiU5tk) | [notes](/articles/2026-12-16-learn-agentgateway-3-2-model-names/) | [lab](/labs/learn-agentgateway/modules/03-providers/03-02-model-names/lab/README.md) |
| 3.3 One endpoint, many API formats | [watch](https://youtu.be/O1L9gO6D63g) | [notes](/articles/2026-12-16-learn-agentgateway-3-3-api-formats/) | [lab](/labs/learn-agentgateway/modules/03-providers/03-03-api-formats/lab/README.md) |
| 3.4 Many providers, one gateway | [watch](https://youtu.be/CTNmKXhBWw0) | [notes](/articles/2026-12-16-learn-agentgateway-3-4-many-providers/) | [lab](/labs/learn-agentgateway/modules/03-providers/03-04-many-providers/lab/README.md) |

### Module 4 · Clients

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 4.1 curl, the Chat Playground, and Client Setup | [watch](https://youtu.be/UaCwiYaXqvM) | [notes](/articles/2026-12-16-learn-agentgateway-4-1-curl-and-playground/) | [lab](/labs/learn-agentgateway/modules/04-clients/04-01-curl-and-playground/lab/README.md) |
| 4.2 The OpenAI and Anthropic SDKs | [watch](https://youtu.be/K83dG9C-t0Q) | [notes](/articles/2026-12-17-learn-agentgateway-4-2-sdks/) | [lab](/labs/learn-agentgateway/modules/04-clients/04-02-sdks/lab/README.md) |
| 4.3 Claude Code through the gateway | [watch](https://youtu.be/iAX2OCJhERU) | [notes](/articles/2026-12-17-learn-agentgateway-4-3-claude-code/) | [lab](/labs/learn-agentgateway/modules/04-clients/04-03-claude-code/lab/README.md) |
| 4.4 Codex, OpenCode, and other agents | [watch](https://youtu.be/7PkrDnV9ow0) | [notes](/articles/2026-12-17-learn-agentgateway-4-4-codex-and-opencode/) | [lab](/labs/learn-agentgateway/modules/04-clients/04-04-codex-and-opencode/lab/README.md) |

### Module 5 · Guardrails

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 5.1 How guardrails work | [watch](https://youtu.be/cF5UlwpS0MU) | [notes](/articles/2026-12-17-learn-agentgateway-5-1-how-guardrails-work/) | no lab |
| 5.2 Regex guards (credentials and personal data) | [watch](https://youtu.be/P9TPoxansA8) | [notes](/articles/2026-12-18-learn-agentgateway-5-2-regex-guards/) | [lab](/labs/learn-agentgateway/modules/05-guardrails/05-02-regex-guards/lab/README.md) |
| 5.3 Webhook guardrails (your own policy service) | [watch](https://youtu.be/LjJFGhHeAjs) | [notes](/articles/2026-12-18-learn-agentgateway-5-3-webhook/) | [lab](/labs/learn-agentgateway/modules/05-guardrails/05-03-webhook/lab/README.md) |
| 5.4 Moderation and cloud guardrails | [watch](https://youtu.be/gMycZc6J9xk) | [notes](/articles/2026-12-18-learn-agentgateway-5-4-moderation-and-cloud/) | [lab](/labs/learn-agentgateway/modules/05-guardrails/05-04-moderation-and-cloud/lab/README.md) |
| 5.5 Layered guardrails, and streaming | [watch](https://youtu.be/7hF5MraOCro) | [notes](/articles/2026-12-18-learn-agentgateway-5-5-layered/) | [lab](/labs/learn-agentgateway/modules/05-guardrails/05-05-layered/lab/README.md) |

### Module 6 · Routing

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 6.1 Transformations | [watch](https://youtu.be/MYlBwmOdqEY) | [notes](/articles/2026-12-18-learn-agentgateway-6-1-transformations/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-01-transformations/lab/README.md) |
| 6.2 Virtual models | [watch](https://youtu.be/yB2w2HV6zY8) | [notes](/articles/2026-12-19-learn-agentgateway-6-2-virtual-models/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-02-virtual-models/lab/README.md) |
| 6.3 Weighted routing | [watch](https://youtu.be/aFZg6DSLmm4) | [notes](/articles/2026-12-19-learn-agentgateway-6-3-weighted/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-03-weighted/lab/README.md) |
| 6.4 Failover | [watch](https://youtu.be/Usn1hKAw2-g) | [notes](/articles/2026-12-19-learn-agentgateway-6-4-failover/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-04-failover/lab/README.md) |
| 6.5 Conditional routing | [watch](https://youtu.be/ZZQH4RoIny0) | [notes](/articles/2026-12-19-learn-agentgateway-6-5-conditional/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-05-conditional/lab/README.md) |
| 6.6 Callout routing | [watch](https://youtu.be/xX-oyvTfs68) | [notes](/articles/2026-12-19-learn-agentgateway-6-6-callout/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-06-callout/lab/README.md) |
| 6.7 Hybrid routing | [watch](https://youtu.be/0zUMJJ1Iy4E) | [notes](/articles/2026-12-20-learn-agentgateway-6-7-hybrid/) | [lab](/labs/learn-agentgateway/modules/06-routing/06-07-hybrid/lab/README.md) |

### Module 14 · Kubernetes

| Lesson | Video | Notes | Lab |
|---|---|---|---|
| 14.1 Two ways to run it | [watch](https://youtu.be/3LhaKq6bmrQ) | [notes](/articles/2026-12-20-learn-agentgateway-14-1-two-ways/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-01-two-ways/lab/README.md) |
| 14.2 A local cluster | [watch](https://youtu.be/D3oMoSzzW3c) | [notes](/articles/2026-12-20-learn-agentgateway-14-2-local-cluster/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-02-local-cluster/lab/README.md) |
| 14.3 Standalone on Kubernetes | [watch](https://youtu.be/XTm10Dwl_gA) | [notes](/articles/2026-12-20-learn-agentgateway-14-3-standalone-helm/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-03-standalone-helm/lab/README.md) |
| 14.4 The control plane | [watch](https://youtu.be/pnfvULqZm5c) | [notes](/articles/2026-12-20-learn-agentgateway-14-4-control-plane/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-04-control-plane/lab/README.md) |
| 14.5 An HTTP route | [watch](https://youtu.be/fKMOELYAcBY) | [notes](/articles/2026-12-21-learn-agentgateway-14-5-http-route/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-05-http-route/lab/README.md) |
| 14.6 An LLM route | [watch](https://youtu.be/CMgP_J0m6Xw) | [notes](/articles/2026-12-21-learn-agentgateway-14-6-llm-route/) | [lab](/labs/learn-agentgateway/modules/14-kubernetes/14-06-llm-route/lab/README.md) |

## Lab files

The labs, configs, manifests, and helper scripts are published here:

[maniak.io/labs/learn-agentgateway/](/labs/learn-agentgateway/README.md)

A lesson's files live at `/labs/learn-agentgateway/modules/<module>/<lesson>/lab/`. Where a lesson changes config, `start/` is the file you begin with and `end/` is the file you should have when you are done. `verify.sh` checks the gateway's behavior and prints PASS or FAIL. Kubernetes manifests for module 14 are in [modules/14-kubernetes/manifests](/labs/learn-agentgateway/modules/14-kubernetes/manifests/kind-config.yaml).

No keys are in these files. [env.example](/labs/learn-agentgateway/env.example) has empty values for `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, and `SESSION_KEY`. Copy it to `.env` and fill in the path you chose. Config files only name the variables, for example `apiKey: "$OPENAI_API_KEY"`. Set `SESSION_KEY` with `openssl rand -hex 32`. If you leave it empty, agentgateway generates a session key and writes it into `config.yaml`.

[versions.env](/labs/learn-agentgateway/versions.env) pins agentgateway `v1.8.1` and the Kubernetes tool versions module 14 uses. [tools/setup.sh](/labs/learn-agentgateway/tools/setup.sh) installs the binary and writes `.env`. [tools/doctor.sh](/labs/learn-agentgateway/tools/doctor.sh) checks the toolkit from lesson 0.3.

- Project: [agentgateway.dev](https://agentgateway.dev)
- Standalone docs: [agentgateway.dev/docs/standalone/latest](https://agentgateway.dev/docs/standalone/latest/)
- Upstream: [github.com/agentgateway/agentgateway](https://github.com/agentgateway/agentgateway)
