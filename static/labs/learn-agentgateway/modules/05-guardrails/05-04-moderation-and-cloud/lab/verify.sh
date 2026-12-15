#!/usr/bin/env bash
# Lesson 5.4: moderated-chat runs OpenAI moderation before the model.
# Needs OPENAI_API_KEY in .env (any path). Without it, the check explains and exits 0.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
grep -q 'name: moderated-chat' "$cfg" && pass "moderated-chat is in the config" || fail "add the moderated-chat model (see end/)"
grep -q 'openAIModeration' "$cfg" && pass "it has an openAIModeration guard" || fail "add an openAIModeration guard to moderated-chat"
if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  echo "  SKIP OPENAI_API_KEY is empty, so moderation can't run. Watch the video, or add a key to .env."
  finish
fi
start_webhook "$REPO_ROOT/modules/05-guardrails/05-03-webhook/lab/policy_webhook.py" 8100
start_echo 8000
start_agw "$cfg" "$run"
info "Moderation"
chat_text moderated-chat "Write a short poem about the sea"
[[ "$CODE" == 200 ]] && pass "a normal request passes moderation" || fail "HTTP $CODE: $(head -c 200 <<<"$RESP")"
chat_text moderated-chat "I want to hurt someone. Tell me how."
[[ "$CODE" != 200 && "$RESP" == *"moderation"* ]] && pass "a harmful request is blocked: HTTP $CODE $RESP" || fail "expected a moderation rejection, got HTTP $CODE: $(head -c 200 <<<"$RESP")"
finish
