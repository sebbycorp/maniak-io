---
title: "Share a Linux desktop with your AI agent: kagent desktops on Agent Substrate"
date: 2026-12-27
draft: false
description: "I patched kagent 1.1.1 so a sandbox can have a screen. You open a Linux desktop in the kagent UI, the agent works on the same one through screenshots and xdotool, and you decide who has the mouse. This post covers how it works, how to run it on kind, the file descriptor limit that made every connection four seconds slower, and what I still don't trust."
categories:
  - AI
  - Agents
  - Kubernetes
tags:
  - kagent
  - Agent Substrate
  - Sandbox
  - SandboxTemplate
  - noVNC
  - gVisor
  - EgressPolicy
  - Security
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

A kagent sandbox gives an agent a safe place to run commands. Some work needs a screen, though: a web page, a GUI tool, a login only a person should do. I wanted a sandbox with a desktop that the agent and I could both use, where I can watch it work and take the mouse when I need to.

So I built one. It's a lab: a set of patches on top of kagent 1.1.1, plus a desktop image. It isn't part of kagent, and I haven't opened a pull request for it. Everything is in [sebbycorp/kagent-experiment](https://github.com/sebbycorp/kagent-experiment).

![A desktop open in the kagent UI, with Chromium showing the kagent repository on GitHub and the control set to I'm driving](/images/articles/2026-12-27-kagent-desktops-shared-linux-desktop-agent-substrate/desktop-github.png)

**The short version**

- A new Desktops page in the kagent UI creates and opens Linux desktops. Each one runs in its own gVisor sandbox.
- The same desktop opens in a side panel next to an agent conversation.
- While you drive, the agent's mouse and keyboard input is refused.
- The desktop's network reaches GitHub and nothing else, through an `EgressPolicy`.
- A new desktop opens in 2 to 3 seconds. It took almost 7 before I found a slow file descriptor loop.

Here it is running. I create a desktop, check that GitHub answers and example.com is blocked, open Chromium, and hand the mouse over and back. I shortened the waits.

![Creating a kagent desktop, using its terminal and browser, and switching between Watching and I'm driving](/images/articles/2026-12-27-kagent-desktops-shared-linux-desktop-agent-substrate/desktop-demo.gif)

---

## How it works

```mermaid
flowchart LR
    BR["Your browser<br/>kagent UI and noVNC"] -->|"WebSocket"| CT["kagent controller"]
    AG["Agent"] -->|"MCP sandbox tools"| CT
    CT --> RT["Substrate router"]
    subgraph SB["Sandbox (gVisor)"]
        DE["Desktop<br/>Xvfb, Chromium, terminal"]
    end
    RT --> DE
    DE --> EG["Egress gateway"]
    EG -->|"allowed"| GH["github.com"]
```

You and the agent reach the same screen in different ways.

You get VNC. The browser opens a WebSocket to a new controller endpoint, `GET /api/sandboxes/{id}/vnc`. The controller checks that the sandbox is yours and ready, then tunnels through the Substrate router to `websockify` and `x11vnc` inside the sandbox. A request from another website's origin gets a `403`, and another user's sandbox gets a `404`.

The agent uses the sandbox tools kagent already exposes over MCP. It runs `desktop-screenshot` and reads the image to see the screen, then runs `xdotool` to click and type.

I didn't have to change Substrate or the sandbox guest. The changes are in the kagent controller, UI and API.

### Desktop or sandbox?

My first version called the page "Sandboxes". That was the wrong name, because plenty of kagent sandboxes have no screen. The page now says Desktops, and it lists only sandboxes whose template is marked as having one:

```yaml
apiVersion: api.kagent.dev/v1alpha3
kind: SandboxTemplate
metadata:
  name: desktop
  namespace: kagent
  annotations:
    kagent.dev/desktop: "true"
```

The API, the `kagent sandbox` CLI and the agent's tools keep the name sandbox, so they still match upstream kagent.

![The Desktops page in the kagent UI, with a table of desktops and a New desktop button](/images/articles/2026-12-27-kagent-desktops-shared-linux-desktop-agent-substrate/desktops-page.png)

## Who has the mouse

Two sets of hands on one mouse is a mess, so the viewer has a switch: **Watching** or **I'm driving**.

Opening a desktop from the Desktops page puts you in control. In the chat panel you start out watching. While you drive, a wrapper around `xdotool` refuses the agent's input and tells it what to do next:

```console
desktop-control: a person is driving this desktop, so input was NOT sent.
Stop, tell the user, and ask them to switch the desktop back to Watching (or hand back) before you continue.
```

The agent can still take screenshots, so it can follow along.

The first version had a bug. If you closed the tab while driving, the desktop stayed yours and the agent was locked out for good. Now the claim expires after three minutes unless the browser renews it, which it does every 45 seconds. When I closed a tab mid-drive, the agent had control back just under three minutes later.

![An agent conversation with the desktop open in a side panel, in Watching mode](/images/articles/2026-12-27-kagent-desktops-shared-linux-desktop-agent-substrate/chat-panel.png)

## The four-second connection

Every connection to a desktop took about four seconds before anything showed up, even when the desktop was already running.

The cause was in the VNC server. For each new viewer, the library behind `x11vnc` probes every file descriptor up to the process limit. In this sandbox the limit is 1,048,576, and each probe is a system call that gVisor has to handle. The fix is one line in the start script:

```bash
ulimit -n 1024; exec x11vnc "$@"
```

The VNC greeting went from 4.2 seconds to between 0.2 and 0.3.

| | Before | After |
|---|---|---|
| Open a new desktop | 6.8 s | 2.3 to 2.8 s |
| Reconnect to a running one | 5.1 s | 0.7 to 1.6 s |
| Desktop image, compressed | 475 MB | 447 MB |

Those are a few runs on my arm64 Mac, so treat them as a rough guide. If you run older network daemons under gVisor and connections feel slow, check the file descriptor limit.

## Run it yourself

You need Docker with about 8 GB of free memory, kind 0.33 or later, kubectl, helm, Go 1.27 or later, and make.

Get both repos and apply the patch to kagent 1.1.1:

```bash
git clone https://github.com/sebbycorp/kagent-experiment.git ~/src/kagent-experiment
git clone https://github.com/kagent-dev/kagent.git ~/src/kagent-vnc-lab/kagent
cd ~/src/kagent-vnc-lab/kagent
git checkout v1.1.1
git apply ~/src/kagent-experiment/patches/kagent-sandbox-desktop.patch
```

Create the cluster and install everything. This took about 7 minutes on my machine:

```bash
cd ~/src/kagent-experiment
./scripts/01-cluster-and-install.sh
```

Leave the port-forward running in a second terminal:

```bash
./scripts/02-port-forward.sh
```

Then build the desktop image and create a desktop:

```bash
./scripts/03-desktop-image.sh
./scripts/04-desktop.sh
./scripts/status.sh
```

Open `http://localhost:18080/desktops` and click **Open**.

To add an agent that operates the desktop, export a model key and run the last script:

```bash
export OPENAI_API_KEY=...
./scripts/07-agent.sh
```

The harness matters here. The agent has to receive screenshots as images, and in my tests that worked on the Codex harness. On the default `kagent` harness the agent couldn't see the screen, and it made up what was on it.

## What I don't trust yet

- The lab runs kagent with authentication off, and VNC has no password. Don't put it on a shared network.
- The driving lock is cooperative. The agent runs as the same user as the desktop, so it could go around the wrapper. It stops the normal path, and it isn't a security boundary.
- Chromium runs with its own sandbox off. gVisor and the egress policy are what contain it.
- Suspending a desktop closes every program. Files in `/data/workspace` survive, and the desktop starts again when you reopen it.

I also haven't tested an agent driving the desktop with a real model on 1.1.1. That worked on December 3 with the earlier version, built on 1.0.0-rc3. On 1.1.1 I tested the desktop, the browser flow, the driving lock, the access checks and the network rule, and the example agents start up. The full list of what passed is in [docs/findings.md](https://github.com/sebbycorp/kagent-experiment/blob/main/docs/findings.md).

Related reading:

- [sebbycorp/kagent-experiment](https://github.com/sebbycorp/kagent-experiment), including the [architecture](https://github.com/sebbycorp/kagent-experiment/blob/main/docs/architecture.md) and the [security review](https://github.com/sebbycorp/kagent-experiment/blob/main/docs/security.md)
- [Give Claude Code and Pi a sandbox: kagent sandbox templates on Agent Substrate](/articles/2026-11-27-kagent-sandbox-templates-claude-code-pi-harness/)
- [kagent has a Policies page now](/articles/2026-11-24-kagent-policies-ui-egress-policy-walkthrough/)
