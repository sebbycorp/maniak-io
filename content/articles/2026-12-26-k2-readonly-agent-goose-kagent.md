---
title: "Santa gave me a 3D printer, so we built an AI agent on kagent to run it"
date: 2026-12-26
draft: false
description: "Santa brought a Creality K2 for Christmas, so we built an AI agent on kagent to run it. This post walks through creating k2, a read-only agent on the goose cluster that checks print status, temperatures, and history while refusing every write: the Agent manifest, the mcp-raker bridge to Moonraker, the k2-read skill, and the k2 plugin allowlist."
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

Santa gave me a Creality K2 3D printer for Christmas, so we built an AI agent on kagent to run it. I'd like to ask an agent how a print is going, what the temperatures are, or what the printer did overnight, and eventually have it handle the printer for me.

We started with an agent that only reads. It's named `k2`, and it can check print status, temperatures, and job history while refusing to heat, move, home, or start a print. It runs on the single-node Talos cluster `goose`, next to the general agent `qwen`, on kagent OSS v1.1.1. The manifests below come from [goose-env](https://github.com/sebbycorp/goose-env). The plugin files are JSON in git, and I show the same fields as YAML. Secret values stay out of git, and they stay out of this post.

## Define the k2 agent

Moonraker will accept a heat command, a home, a start, a pause, a cancel, a file upload, or a delete if something with the right token asks. Handing an agent that kind of access to a printer Santa just dropped off felt like a bad first move, so `k2` is only allowed to look at the printer.

`k2` is a kagent `Agent` in namespace `kagent`. It uses the same Harness `kagent` and the same default model as `qwen`, OpenAI `gpt-6-luna`. The system prompt tells it to load the `k2-read` skill, use the plugin tools, and refuse heat, move, home, start, pause, resume, cancel, upload, delete, and G-code. If the model asks for a write tool anyway, the plugin allowlist drops it. `qwen` stays the general agent, and `k2` is only for the printer.

This is `k8s/agents/k2.yaml`:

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

## Bridge kagent to Moonraker

The printer is at `172.16.10.61`, and Moonraker listens at `http://172.16.10.61:7125`, which is the URL the manifests set. To reach it, `k2` talks to an in-cluster MCP bridge, `mcp-raker`, and the bridge talks to the printer.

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

The Moonraker bridge is `k8s/agents/mcp-raker.yaml`. It runs [lexfrei/mcp-raker](https://github.com/lexfrei/mcp-raker) `0.2.0` behind a ClusterIP Service on port 8080. The token comes from Secret `mcp-raker-auth`, which CI creates if it is missing. The token value is absent from the file.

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

`MOONRAKER_ENABLE_ADMIN` is unset, so admin tools stay off. Liveness and readiness are TCP probes on 8080 that check whether the bridge process is listening.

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

The sandbox is allowed to reach that Service by `k8s/agents/k2-mcp-raker-egress.yaml`, which the agent references through `egressPolicyRefs`. The gateway injects the bearer token from Secret key `token`.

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

The plugin sends a placeholder `Authorization: Bearer kagent-credential-injected`, and the egress gateway is configured to replace that with the token from the Secret.

## Write the k2-read skill

The skill is `k2-read`, packaged as a `FROM scratch` OCI image that copies `SKILL.md`. `k2.yaml` pins it by digest:

```text
ghcr.io/sebbycorp/k2-read@sha256:12b7e7c3f126e2edbbcd05b801159e589c676b5c4602afc15f22ba47e5060afc
```

This is `k8s/kagent-packages/skills/k2-read/SKILL.md`. The header is YAML:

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

The skill tells the agent which tool to call for each kind of printer fact, to answer only from tool results, and to refuse any request to change the printer. It also notes that webcam tools return metadata, not a live stream, and that the agent should never ask for, print, or store API keys or tokens.

## Build the k2 plugin allowlist

The system prompt and the skill tell the model what not to do. The plugin enforces it. The plugin image is also `FROM scratch`, and it copies `plugin.json`, `mcp.json`, and the `k2-read-mcp` binary. `k2.yaml` pins it by digest:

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

Write and admin tools stay off the list. If the model asks for `moonraker_print_start`, the plugin refuses it. The unit test `TestReadOnlyFilterAndForward` checks that against a fake HTTP server: `tools/list` keeps `moonraker_printer_info`, drops `moonraker_print_start`, and a call to the write tool comes back as read-only.

## Where the read-only guardrails sit

Santa's printer now has an agent that can look at it, and four layers keep it read-only. The system prompt tells `k2` to refuse writes, the `k2-read` skill repeats that rule, the plugin allowlist blocks write tools even if the model asks for them, and the `k2-mcp-raker` EgressPolicy limits the sandbox to the `mcp-raker` bridge and injects the token. Once you're happy watching prints with `k2`, you can decide which write tools to expose next.
