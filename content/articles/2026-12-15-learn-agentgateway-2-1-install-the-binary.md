---
title: "agentgateway 2.1: Install the binary"
date: 2026-12-15T00:09:00Z
draft: false
description: "Install agentgateway and agctl at the pinned v1.8.1 binary, and see the same build as the Docker image."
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

Lesson 1.5 was the four kinds of traffic. This is the first lesson of Module 2, Install and first run. It installs the two tools the rest of the course uses: agentgateway, the gateway, and agctl, the CLI that manages it.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/YgrG0Q_7pk0" title="agentgateway 2.1: Install the binary" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/YgrG0Q_7pk0).

## The binary

Three install options: a binary, a Docker image, and a Helm chart for Kubernetes. The course uses the binary, for the fastest feedback loop.

Pin a version, v1.8.1, instead of latest. Config fields change between releases.

The install script downloads the binary for your OS from GitHub releases, verifies its checksum, and puts it in `/usr/local/bin`.

`agentgateway --version` shows the version, the git revision, the Rust version, and the build target. On Linux the target ends in `musl`, a static binary with no dependencies.

agctl talks to the gateway's admin API on `localhost:15000`. It lists models, reads logs, checks budgets, and applies config. Keep agctl and the gateway on the same version.

The same binary ships as the image `cr.agentgateway.dev/agentgateway:v1.8.1`.

The docs page this lesson follows: [Install the binary](https://agentgateway.dev/docs/standalone/latest/documentation/setup/install/binary/). The release is [v1.8.1](https://github.com/agentgateway/agentgateway/releases/tag/v1.8.1).

## Chapters

- 0:00 Intro
- 0:10 Install options
- 0:22 Why pin a version
- 0:59 Agctl
- 1:21 The same binary in Docker
- 1:37 Recap and what's next

## Code

```sh
curl -sL https://agentgateway.dev/install | bash -s -- --version v1.8.1
agentgateway --version
```

```json
{
  "version": "1.8.1",
  "git_revision": "b22a72a024a29699b559ea8df2deb32c7bcb4ccf",
  "rust_version": "1.100.0",
  "build_profile": "release",
  "build_target": "x86_64-unknown-linux-musl",
  "crypto_backend": "aws-lc-rs",
  "crypto_fips": false
}
```

```sh
# agctl: pick your platform's file (agctl-darwin-arm64, agctl-linux-amd64, agctl-linux-arm64)
curl -sLo agctl https://github.com/agentgateway/agentgateway/releases/download/v1.8.1/agctl-linux-amd64
chmod +x agctl
sudo mv agctl /usr/local/bin/
agctl version
```

Docker instead:

```sh
docker run --rm cr.agentgateway.dev/agentgateway:v1.8.1 --version
```

Check your work:

```sh
modules/02-install-and-first-run/02-01-install/lab/verify.sh
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/02-install-and-first-run/02-01-install/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/02-install-and-first-run/02-01-install/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [1.5 Four kinds of traffic](/articles/2026-12-15-learn-agentgateway-1-5-four-kinds-of-traffic/) · [video](https://youtu.be/4sqwGNWLv_s)
- Next: [2.2 Zero-config start](/articles/2026-12-15-learn-agentgateway-2-2-zero-config-start/)
- Lab: [02-01-install](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/02-install-and-first-run/02-01-install/lab)
- Install: [Install the binary](https://agentgateway.dev/docs/standalone/latest/documentation/setup/install/binary/)
- Release: [v1.8.1](https://github.com/agentgateway/agentgateway/releases/tag/v1.8.1)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
