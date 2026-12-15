# Lab 4.4: Codex, OpenCode and other agents

**Goal:** connect OpenCode on any path, and Codex on paths A and B.

| Client | API format | Path A | Path B | Path C |
|---|---|---|---|---|
| OpenCode | chat completions | ✓ | ✓ | ✓ |
| Codex | Responses | ✓ | ✓ | ✗ (400: the Anthropic provider rejects Responses requests) |

Use your lesson 4.3 config. Set the gateway credential both tools send. It's a placeholder for now:
```sh
export AGENTGATEWAY_API_KEY=agentgateway-local
```

## OpenCode

1. Install OpenCode (https://opencode.ai/docs/).
2. Copy [`opencode.json`](opencode.json) into the folder you'll run OpenCode in. It
   defines an `agentgateway` provider with `baseURL: http://localhost:4000/v1`, the key
   from `AGENTGATEWAY_API_KEY`, and the model `course-chat`.
3. Run a prompt:
   ```sh
   opencode run "List the files in tools/ and say what each one does"
   ```

## Codex (paths A and B)

1. Install the Codex CLI.
2. Copy the profile:
   ```sh
   mkdir -p ~/.codex
   cp modules/04-clients/04-04-codex-and-opencode/lab/codex-agentgateway.config.toml ~/.codex/agentgateway.config.toml
   ```
   It sets `base_url = "http://localhost:4000/v1"`, `wire_api = "responses"` and
   `env_key = "AGENTGATEWAY_API_KEY"`.
3. Start Codex with the profile:
   ```sh
   codex --profile agentgateway -m course-chat
   ```

## See both in the logs

Open **LLM → Logs**. OpenCode's requests come in as chat completions, Codex's as Responses.

## Other clients

Cursor, Continue, GitHub Copilot, Claude Desktop and Devin have their own pages under
[LLM clients](https://agentgateway.dev/docs/standalone/latest/integrations/llm/clients/),
and **LLM → Client Setup** writes the settings for most of them.

## Check your work

```sh
modules/04-clients/04-04-codex-and-opencode/lab/verify.sh ~/agw-course/config.yaml
```
If OpenCode is installed, the check also runs `opencode run` through the gateway.
