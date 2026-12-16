---
title: "agentgateway 2.4: The UI tour"
date: 2026-12-15T00:13:00Z
draft: false
description: "Add two lines so the UI is served on port 4000, then walk the home page, the left menu, and the echo route from lesson 2.3."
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

Lesson 2.3 wrote a config.yaml with one gateway and one echo route. agentgateway ships with a web UI, and it is worth walking through once before it fills up with traffic.

<div style="max-width:800px;margin:1.5rem auto;">
<div style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;border-radius:12px;">
<iframe src="https://www.youtube.com/embed/8VKIuLNZEmU" title="agentgateway 2.4: The UI tour" style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowfullscreen></iframe>
</div>
</div>

[Watch on YouTube](https://youtu.be/8VKIuLNZEmU).

## Add the UI to config.yaml

Add two lines to `config.yaml` and save: `ui:` with `gateways: default`. The UI is served on the default gateway at port 4000. Without those lines it is still there, but only on the admin port 15000, and only from this machine.

Run it with `agentgateway -f config.yaml`. The log says `serving UI at http://localhost:4000/ui`. Open http://localhost:4000/ui/.

The home page shows the warning "UI is exposed without authentication". The fix is under Settings, covered in Part four, plus three cards: LLM, MCP, and Traffic. Traffic shows 1 gateway and 1 route, the config from lesson 2.3.

The menu on the left follows the course. LLM is Part two: Models, Providers, Policies, Guardrails, Virtual API Keys, Costs, Analytics, Logs, Client Setup, and Chat Playground. MCP is Part three. Traffic has Gateways and Routes, the echo route with backend `127.0.0.1:8000`. Tools has the CEL Playground, where you test a CEL expression before it goes in config, and Raw Configuration, the config the UI works with, as YAML.

One question to ask of any UI: when you change something there, where is it saved? The storage mode decides (lesson 2.6). The course rule: the YAML file is the source of truth. Use the UI to look and the file to change.

The docs pages this lesson follows: [Launch the UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/launch-ui/) and [Gateway UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/gateway-ui/).

## Chapters

- 0:00 Intro
- 0:19 The home page
- 0:38 The menu on the left
- 0:59 Routes, CEL Playground and Raw Configuration
- 1:26 Where do UI edits go?
- 1:45 Recap and what's next

## Code

```yaml
# add to config.yaml and save
ui:
  gateways: default
```

```yaml
# ~/agw-course/config.yaml (lab end)
# yaml-language-server: $schema=https://agentgateway.dev/schema/config
gateways:
  default:
    port: 4000
ui:
  gateways: default
routes:
- name: echo
  backends:
  - host: 127.0.0.1:8000
```

```sh
agentgateway -f config.yaml
# log: serving UI at http://localhost:4000/ui
# open http://localhost:4000/ui/
```

Check your work:

```sh
modules/02-install-and-first-run/02-04-ui-tour/lab/verify.sh ~/agw-course/config.yaml
```

The same check is on this site: [verify.sh](/labs/learn-agentgateway/modules/02-install-and-first-run/02-04-ui-tour/lab/verify.sh). Lab notes: [README](/labs/learn-agentgateway/modules/02-install-and-first-run/02-04-ui-tour/lab/README.md).

## In the course

- Course index: [Learn agentgateway: the full course](/articles/2026-12-15-learn-agentgateway-the-full-course/)
- Playlist: [Learn agentgateway](https://www.youtube.com/playlist?list=PLSxdTEH2pJY4)
- Previous: [2.3 Your first config.yaml](/articles/2026-12-15-learn-agentgateway-2-3-your-first-config-yaml/) · [video](https://youtu.be/Y4jYfmUpJbc)
- Next: [2.5 The local database: the foundation for logs and cost](/articles/2026-12-15-learn-agentgateway-2-5-the-local-database/)
- Lab: [02-04-ui-tour](https://github.com/agentgateway-course/learn-agentgateway/tree/main/modules/02-install-and-first-run/02-04-ui-tour/lab)
- Launch the UI: [Launch the UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/launch-ui/)
- Gateway UI: [Gateway UI](https://agentgateway.dev/docs/standalone/latest/documentation/setup/ui/gateway-ui/)
- Course repo: [agentgateway-course/learn-agentgateway](https://github.com/agentgateway-course/learn-agentgateway)
