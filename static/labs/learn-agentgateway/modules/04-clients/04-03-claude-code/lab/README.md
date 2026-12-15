# Lab 4.3: Claude Code through the gateway

**Goal:** Claude Code sends its requests through agentgateway, and the client's
credentials stop at the gateway.

**Which path?** Anthropic supports Claude Code through a gateway with Claude models, which
is path C. On paths A and B the gateway translates the requests and it can work, but
Anthropic doesn't support it, and a small local model can't do real coding work. Do the
lab for the traffic, not the coding.

## Steps

1. Install Claude Code: `npm install -g @anthropic-ai/claude-code`

2. Point it at the gateway. The token is a placeholder: the gateway doesn't check client
   keys yet (virtual keys come in Module 8).
   ```sh
   export ANTHROPIC_BASE_URL=http://localhost:4000
   export ANTHROPIC_AUTH_TOKEN=agentgateway-local
   export CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1
   ```

3. Test the connection first:
   ```sh
   curl -s "$ANTHROPIC_BASE_URL/v1/messages" \
     -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" -H 'anthropic-version: 2023-06-01' \
     -H 'content-type: application/json' \
     -d '{"model":"course-chat","max_tokens":20,"messages":[{"role":"user","content":"hi"}]}' | jq .type
   ```
   `"message"` means the address and the model work.

4. Start Claude Code and run `/status`:
   ```sh
   claude --model course-chat
   ```
   The **Anthropic base URL** line shows `http://localhost:4000`. Claude Code may warn
   that it doesn't recognize `course-chat` and will assume a 200k-token context window.
   That's expected.

5. Ask it something about this repo, then open **LLM → Logs**. One question produces
   several model calls, plus calls to `/v1/messages/count_tokens`.

6. **Paths A and B: stop client credentials at the gateway.** The Anthropic provider
   replaces the client's credential itself. On Ollama, the client's `Authorization` and
   `x-api-key` headers pass through to the backend. On OpenAI, `x-api-key` passes
   through. Add this to each model (see [`end/`](end/)):
   ```yaml
       requestHeaders:
         remove:
         - authorization
         - x-api-key
   ```
   The gateway still adds its own provider key afterwards.

> Never put your real provider key in a client. The client gets a gateway credential,
> and the gateway holds the provider key.

## Check your work

```sh
modules/04-clients/04-03-claude-code/lab/verify.sh ~/agw-course/config.yaml
```
If Claude Code is installed, the check also runs `claude -p` through the gateway.
