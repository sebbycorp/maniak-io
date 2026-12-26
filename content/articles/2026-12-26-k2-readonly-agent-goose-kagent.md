---
title: "Santa gave me a 3D printer, so we built an AI agent on kagent to run it"
date: 2026-12-26
draft: false
description: "Santa brought a Creality K2 for Christmas, and I want an AI agent on kagent to run it. Step one is k2, a read-only agent on the goose cluster that can look at the printer and refuse every write. The Moonraker bridge is up. The skill and plugin packages are still private, so after the second merge the agent is not Ready. The printer did not answer from my Mac, and I have no live readings from it."
categories:
  - AI
  - Agents
  - Kubernetes
tags:
  - kagent
  - Agent Substrate
  - MCP
  - Moonraker
  - Klipper
  - Creality K2
  - EgressPolicy
  - GHCR
  - Security
author: "Sebastian Maniak"
---

**By Sebastian Maniak**

Santa gave me a 3D printer for Christmas: a Creality K2, which now sits on the lab LAN at `172.16.10.61`. The obvious next move was to get an AI agent to run it. I'd like to ask an agent how a print is going, what the temperatures are, or what the printer did overnight, and eventually have it handle the printer for me.

Before any agent gets to start, pause, or cancel a print, I want it to be able to watch the printer without touching it. So the first agent we built only reads. It's named `k2`, and it should be able to answer questions about the printer while being unable to heat, move, home, or start a print. It lives on the single-node Talos cluster `goose`, next to the general agent `qwen`. The cluster runs kagent OSS v1.1.1.

This post follows [goose-env](https://github.com/sebbycorp/goose-env) on `main` after [PR 33](https://github.com/sebbycorp/goose-env/pull/33) and [PR 34](https://github.com/sebbycorp/goose-env/pull/34). PR 33 merged at 2:08 PM America/Toronto on December 26, 2026, and PR 34 merged at 2:38 PM America/Toronto the same day. The Kubernetes YAML below is copied from that branch. The plugin files are JSON in git, and I show the same fields as YAML. Secret values stay out of git, and they stay out of this post.

The printer did not answer from my Mac. I never confirmed that the cluster can reach Moonraker. The kagent UI at `http://172.16.10.54:30500` did not answer from the Mac either (no route to host). So I have no screenshots, and no printer temperatures, job state, or firmware versions to report yet.

## Step one: an agent that can only look

Moonraker will accept a heat command, a home, a start, a pause, a cancel, a file upload, or a delete if something with the right token asks. Handing an agent that kind of access to a printer Santa just dropped off felt like a bad first move, so `k2` is only allowed to look at the printer.

`k2` is a kagent `Agent` in namespace `kagent`. It uses the same Harness `kagent` and the same default model as `qwen`, OpenAI `gpt-6-luna`. The system prompt tells it to load the `k2-read` skill, use the plugin tools, and refuse heat, move, home, start, pause, resume, cancel, upload, delete, and G-code. If the model asks for a write tool anyway, the plugin allowlist drops it.

`qwen` stays the general agent, and `k2` is only for the printer.

This is `k8s/agents/k2.yaml` on `main`:

```yaml
# Creality K2 printer agent. Read-only Moonraker tools via the k2 plugin.
# qwen stays the general assistant. Same Harness and default ModelConfig.
# Skill and plugin images are digest-pinned public OCI packages.
apiVersion: api.kagent.dev/v1alpha3
kind: Agent
metadata:
  name: k2
  namespace: kagent
spec:
  template:
    inline:
      modelConfig:
        name: default-model-config
      description: Read-only status for the Creality K2 at 172.16.10.61.
      systemPrompt: |-
        You report status for the Creality K2 3D printer at 172.16.10.61.
        Load the k2-read skill and use the k2 plugin tools for every printer fact.
        If a tool fails, say so.
        This agent is read-only. Do not heat, move, home, start, pause, resume,
        cancel, upload, delete, or run G-code. If asked to do any of those, refuse
        and explain that print control is not enabled.
      skills:
        - name: k2-read
          source:
            oci: ghcr.io/sebbycorp/k2-read@sha256:12b7e7c3f126e2edbbcd05b801159e589c676b5c4602afc15f22ba47e5060afc
      plugins:
        - source:
            oci: ghcr.io/sebbycorp/k2@sha256:9381bb602ff037ff32656f29952c8eb91cea06a4d827976859725d5f3a4ca92f
  harnessRef:
    name: kagent
  egressPolicyRefs:
    - name: k2-mcp-raker
```

The file comment still calls those OCI packages public, but anonymous pulls came back unauthorized.

## How the agent reaches the printer

The printer sits on the LAN. If Moonraker is running on this unit, it would listen at `http://172.16.10.61:7125`, and that is the URL the manifests set. I have not confirmed that the cluster can reach it.

`k2` talks to an in-cluster MCP bridge, and the bridge is the process that would talk to the printer.

```mermaid
flowchart LR
  UI["kagent UI<br/>172.16.10.54:30500"] --> K2["Agent k2"]
  K2 --> Plugin["Plugin k2<br/>k2-read-mcp"]
  Plugin --> Bridge["mcp-raker<br/>ClusterIP :8080/mcp"]
  Bridge --> Moonraker["Moonraker<br/>172.16.10.61:7125"]
  K2 --> Skill["Skill k2-read"]
```

| Piece | Where it lives | What it is for |
| --- | --- | --- |
| Agent `k2` | `k8s/agents/k2.yaml` | The chat agent. Read-only instructions. Skill and plugin pins. |
| Skill `k2-read` | OCI `ghcr.io/sebbycorp/k2-read` | Instructions the agent is supposed to load. |
| Plugin `k2` | OCI `ghcr.io/sebbycorp/k2` | A stdio MCP server, `k2-read-mcp`, that filters tools. |
| `mcp-raker` | Deployment and Service in `kagent` | [lexfrei/mcp-raker](https://github.com/lexfrei/mcp-raker) `0.2.0`. Talks to Moonraker. |
| `RemoteMCPServer` `mcp-raker` | `http://mcp-raker.kagent.svc.cluster.local:8080/mcp` | How kagent finds the bridge. |
| `EgressPolicy` `k2-mcp-raker` | namespace `kagent` | Lets `k2` reach the bridge. Injects the Moonraker token. |

The Moonraker bridge is `k8s/agents/mcp-raker.yaml`. The token comes from Secret `mcp-raker-auth`, which CI creates if it is missing. The token value is absent from the file.

```yaml
# Moonraker MCP bridge for the Creality K2 at 172.16.10.61:7125.
# Auth token lives in Secret mcp-raker-auth (created by CI if missing; never in git).
# Admin tools stay off. The k2 agent binds only the read-only tool names.
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mcp-raker
  namespace: kagent
  labels:
    app: mcp-raker
spec:
  replicas: 1
  selector:
    matchLabels:
      app: mcp-raker
  template:
    metadata:
      labels:
        app: mcp-raker
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 65534
        runAsGroup: 65534
        fsGroup: 65534
      containers:
        - name: mcp-raker
          image: ghcr.io/lexfrei/mcp-raker:0.2.0
          imagePullPolicy: IfNotPresent
          ports:
            - name: mcp
              containerPort: 8080
          env:
            - name: MOONRAKER_URL
              value: http://172.16.10.61:7125
            - name: MCP_HTTP_HOST
              value: "0.0.0.0"
            - name: MCP_HTTP_PORT
              value: "8080"
            - name: MCP_HTTP_TOKEN
              valueFrom:
                secretKeyRef:
                  name: mcp-raker-auth
                  key: token
            - name: MOONRAKER_TOKEN_FILE
              value: /tmp/mcp-raker-token.json
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          resources:
            requests:
              cpu: 10m
              memory: 32Mi
            limits:
              cpu: 200m
              memory: 128Mi
          readinessProbe:
            tcpSocket:
              port: mcp
            periodSeconds: 5
          livenessProbe:
            tcpSocket:
              port: mcp
            periodSeconds: 10
          volumeMounts:
            - name: tmp
              mountPath: /tmp
      volumes:
        - name: tmp
          emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: mcp-raker
  namespace: kagent
  labels:
    app: mcp-raker
spec:
  type: ClusterIP
  selector:
    app: mcp-raker
  ports:
    - name: mcp
      port: 8080
      targetPort: mcp
```

`MOONRAKER_ENABLE_ADMIN` is unset, so admin tools stay off. Liveness and readiness are TCP probes on 8080 that check whether the bridge process is listening. A Ready `mcp-raker` pod only shows that the bridge is up inside the cluster.

kagent finds the bridge through `k8s/agents/mcp-raker-server.yaml`. The Authorization header is a Secret reference, including the `Bearer ` prefix, from key `authorization`.

```yaml
# Streamable HTTP MCP endpoint for mcp-raker. The Authorization header value
# (including the "Bearer " prefix) comes from Secret mcp-raker-auth.
apiVersion: api.kagent.dev/v1alpha3
kind: RemoteMCPServer
metadata:
  name: mcp-raker
  namespace: kagent
spec:
  description: Read-only Moonraker tools for the Creality K2 at 172.16.10.61
  protocol: STREAMABLE_HTTP
  url: http://mcp-raker.kagent.svc.cluster.local:8080/mcp
  timeout: 30s
  headersFrom:
    - name: Authorization
      valueFrom:
        type: Secret
        name: mcp-raker-auth
        key: authorization
```

The sandbox is allowed to reach that Service by `k8s/agents/k2-mcp-raker-egress.yaml`. The gateway injects the bearer token from Secret key `token`.

```yaml
# Lets the k2 agent sandbox reach mcp-raker. The gateway injects the
# bearer token from Secret mcp-raker-auth. The token is not in git.
# Origin uses the cluster DNS name: egress policies reject IP addresses,
# and plugin mcp.json rejects non-loopback HTTP URLs.
apiVersion: api.kagent.dev/v1alpha3
kind: EgressPolicy
metadata:
  name: k2-mcp-raker
  namespace: kagent
spec:
  destinations:
    - origin: http://mcp-raker.kagent.svc.cluster.local:8080
      rules:
        - header: Authorization
          prefix: "Bearer "
          secretKeyRef:
            name: mcp-raker-auth
            key: token
```

The plugin sends a placeholder `Authorization: Bearer kagent-credential-injected`, and the egress gateway is supposed to replace that with the token from the Secret.

## What PR 33 put on the cluster

PR 33 added the agent, the bridge, the `RemoteMCPServer`, and the egress policy. After that merge, the infra apply succeeded and showed:

- `k2` Ready True, with the message that the ActorTemplate golden snapshot is ready
- `mcp-raker` 1/1
- `RemoteMCPServer` `mcp-raker` Accepted
- Secret `mcp-raker-auth` present
- `qwen` still Ready

There was a PodSecurity warning because the `mcp-raker` pod does not set `seccompProfile`. The namespace enforces privileged, so the pod started anyway.

Agent Ready and `RemoteMCPServer` Accepted mean kagent can talk to the in-cluster bridge. Moonraker at `172.16.10.61:7125` is a separate check. I got no Moonraker response from the Mac, and I have no confirmed cluster-to-printer check.

## What the skill tells the agent

The skill is `k2-read`, and the image is a `FROM scratch` copy of `SKILL.md`. After PR 34, `k2.yaml` pins:

```text
ghcr.io/sebbycorp/k2-read@sha256:12b7e7c3f126e2edbbcd05b801159e589c676b5c4602afc15f22ba47e5060afc
```

This is `k8s/kagent-packages/skills/k2-read/SKILL.md` on `main`. The header is YAML:

```yaml
---
name: k2-read
description: Read Creality K2 printer status from Moonraker. Use this skill whenever the user asks about the K2, the printer, temperatures, a running job, files, history, or webcams.
---
```

```markdown
# Read the Creality K2

The printer is the Creality K2 at `172.16.10.61`. Moonraker listens at `http://172.16.10.61:7125`. The in-cluster `mcp-raker` Service reaches that printer. This skill is read-only.

## Instructions

1. Load this skill before answering a printer question.
2. Call the `k2` plugin tools. They are the tool surface for this agent:
   - `moonraker_server_info` for Moonraker and Klippy state
   - `moonraker_printer_info` for hostname, firmware, and printer state
   - `moonraker_objects_query` for job state, filename, progress, and temperatures
   - `moonraker_temperature_store` for recent heater readings
   - `moonraker_objects_list` for Klipper objects the printer actually exposes
   - `moonraker_files_list` for G-code files
   - `moonraker_history_list` and `moonraker_history_totals` for recent jobs
   - `moonraker_webcams_list` for camera metadata
3. If a plugin tool fails, say so. Do not invent printer state.
4. Answer from the tool result. Quote temperatures in Celsius, job state, filename, and progress when those fields are present.
5. Refuse requests to heat, move, home, start, pause, resume, cancel, upload, delete, or run G-code. Print control is not enabled.

## Notes

- Stock K2 firmware is Klipper plus Moonraker. Extra objects such as chamber heaters or CFS slots may be missing; treat them as optional.
- Webcam tools return metadata, not a live stream.
- Do not ask for, print, or store API keys or tokens.
```

The skill tells the agent that stock K2 firmware is Klipper plus Moonraker, though I have not confirmed the firmware on the unit at `172.16.10.61`. It also tells the agent to quote temperatures and job state when the tools return them. I have no such tool results from this printer.

## What the plugin allows

The plugin image is also `FROM scratch`. It copies `plugin.json`, `mcp.json`, and the `k2-read-mcp` binary. After PR 34, `k2.yaml` pins:

```text
ghcr.io/sebbycorp/k2@sha256:9381bb602ff037ff32656f29952c8eb91cea06a4d827976859725d5f3a4ca92f
```

`plugin.json` and `mcp.json` are JSON in the repo. Here are the same fields as YAML:

`k8s/kagent-packages/plugins/k2/plugin.json`:

```yaml
$schema: https://agent-plugins.org/schemas/1.0.0/plugin.schema.json
name: k2
description: Read-only tool surface for the Creality K2 printer.
```

`k8s/kagent-packages/plugins/k2/mcp.json`:

```yaml
$schema: https://agent-plugins.org/schemas/1.0.0/mcp.schema.json
mcpServers:
  k2:
    type: stdio
    command: ./bin/k2-read-mcp
    env:
      MCP_RAKER_URL: http://mcp-raker.kagent.svc.cluster.local:8080/mcp
```

`mcp.json` starts `./bin/k2-read-mcp` over stdio and points it at the in-cluster bridge. The binary keeps a fixed allowlist of 25 read-only `moonraker_*` tools:

| Tool | What a successful call would return |
| --- | --- |
| `moonraker_mcp_version` | Bridge version |
| `moonraker_server_info` | Moonraker server info |
| `moonraker_printer_info` | Printer info |
| `moonraker_objects_list` | Object names |
| `moonraker_objects_query` | Object values |
| `moonraker_query_endstops` | Endstop state |
| `moonraker_temperature_store` | Temperature history |
| `moonraker_gcode_store` | Recent G-code |
| `moonraker_gcode_help` | G-code help text |
| `moonraker_files_list` | File list |
| `moonraker_files_directory` | Directory listing |
| `moonraker_files_roots` | File roots |
| `moonraker_files_metadata` | File metadata |
| `moonraker_files_thumbnails` | Thumbnails |
| `moonraker_history_list` | Job history |
| `moonraker_history_totals` | History totals |
| `moonraker_history_job` | One job |
| `moonraker_jobqueue_status` | Job queue |
| `moonraker_system_info` | Host system info |
| `moonraker_proc_stats` | Process stats |
| `moonraker_sensors_list` | Sensors |
| `moonraker_sensors_info` | Sensor info |
| `moonraker_sensors_measurements` | Sensor readings |
| `moonraker_webcams_list` | Webcam list |
| `moonraker_webcams_get` | One webcam |

Write and admin tools stay off the list. If the model asks for `moonraker_print_start`, the plugin refuses it. The unit test `TestReadOnlyFilterAndForward` checks that against a fake HTTP server: `tools/list` keeps `moonraker_printer_info`, drops `moonraker_print_start`, and a call to the write tool comes back as read-only. I have no successful tool results from this K2.

## What PR 34 changed, and what failed

PR 34 attached the skill and the plugin to `k2`, added the `k2-read` and `k2` package sources, and kept the egress policy. The manifests on `main` now point at those two digest pins.

Anonymous GHCR token and manifest requests for both `ghcr.io/sebbycorp/k2-read` and `ghcr.io/sebbycorp/k2` returned `401 UNAUTHORIZED`, and signed-out GitHub package pages returned 404. The README and comments call the packages public, which doesn't match those pulls.

The publish workflow after the PR 34 merge, [run 51998310493](https://github.com/sebbycorp/goose-env/actions/runs/51998310493), failed at the step named `Require public packages`. An anonymous `docker pull` of the `k2-read` digest came back unauthorized.

The infra apply after that merge, [run 51998310486](https://github.com/sebbycorp/goose-env/actions/runs/51998310486), also failed. The platform job applied the objects and `mcp-raker` rolled out, then `kubectl wait` timed out. The log lines were:

```text
timed out waiting for the condition on agents/k2
timed out waiting for the condition on agents/platform-agent
timed out waiting for the condition on agents/qwen
```

The Status dump right after that, at 2:51 PM America/Toronto, showed:

- `k2` Ready False
- `platform-agent` Ready True
- `qwen` Ready True
- `mcp-raker` Deployment 1/1, pod Running, image `ghcr.io/lexfrei/mcp-raker:0.2.0`
- `RemoteMCPServer` `mcp-raker` Accepted True

`k2` conditions at that moment:

- Accepted True
- EgressPoliciesApplied True, "All requested egress grants are admitted"
- ResolvedRefs True
- Compatible True
- Ready False, reason `ActorTemplateRetrying`, message `golden build failed (GoldenActorCrashed): could not pull image ghcr.io/sebbycorp/k2@sha256:9381bb602ff037ff32656f29952c8eb91cea06a4d827976859725d5f3a4ca92f, retry 4 at 2026-12-26T19:58:22Z`

That retry time is 2:58 PM America/Toronto. I'm reporting the condition as it was logged, and I don't have a later Ready check.

The atelet logs show why the golden build crashed. The new actor template mounts both packages as skill volumes, and pulls of `ghcr.io/sebbycorp/k2` and `ghcr.io/sebbycorp/k2-read` failed with:

```text
GET https://ghcr.io/token?scope=repository%3Asebbycorp%2Fk2%3Apull&service=ghcr.io: UNAUTHORIZED: authentication required
```

and the same `UNAUTHORIZED` for `k2-read`. The kagent runtime image `ghcr.io/kagent-dev/kagent/golang-adk` was a cache hit, while the private packages missed.

After PR 34, the bridge is still up and `qwen` is still Ready, but `k2` is not Ready. The skill and plugin never loaded on the cluster.

## What I could not check

The kagent UI is a NodePort on the goose node at `http://172.16.10.54:30500`. From my Mac that URL did not answer, with a no route to host error, so I have no screenshots of the agent list, the `k2` chat, or a tool call.

Moonraker at `172.16.10.61` also did not answer from the Mac. I have no `/server/info`, no `/printer/info`, no temperatures, and no job state.

I couldn't confirm that `mcp-raker` can reach `http://172.16.10.61:7125` from the cluster. The apply logs never call Moonraker, and the TCP probes on port 8080 only show that the bridge is listening inside the cluster.

I also can't say the agent answered a printer question. After PR 34 it is not Ready, because the cluster cannot pull the private skill and plugin images.

## Where this stands

Git describes the agent for Santa's printer as read-only: the prompt, the skill, the plugin allowlist, the egress policy, and a Moonraker bridge aimed at `172.16.10.61:7125`.

The cluster facts I can stand behind:

- After PR 33, `k2` was Ready, and the bridge was up.
- After PR 34, the skill and plugin are pinned in git, the packages are private, the cluster cannot pull them, and `k2` is not Ready.
- `mcp-raker` stayed 1/1, and `RemoteMCPServer` `mcp-raker` stayed Accepted.
- `qwen` stayed Ready.
- I have no live printer readings, and no UI screenshots.

The next useful step is making those two GHCR packages pullable by the cluster, then waiting for `k2` to become Ready again. After that, a Moonraker check from the cluster and a real tool call would tell me whether the printer is on the other side of the bridge. Once `k2` can reliably watch the printer, the next stage of running it with an agent is deciding which write controls, if any, to hand over.
