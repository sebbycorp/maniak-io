#!/usr/bin/env bash
# Lesson 5.3: the policy webhook rejects, masks and passes, and a webhook that is down
# fails closed (503).
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_webhook "$lab/policy_webhook.py" 8100
start_echo 8000
start_agw "$cfg" "$run"
db="$run/data/agw.db"

info "Pass"
chat_text course-chat "Say hello"
[[ "$CODE" == 200 ]] && pass "a normal request passes" || fail "HTTP $CODE: $(head -c 150 <<<"$RESP")"
grep -q '/request   pass' "$WORK/webhook.log" && pass "the webhook saw /request and passed it" || fail "the webhook wasn't called: add '- webhook: { target: { host: localhost:8100 } }' to the request guards"

info "Reject"
chat_text course-chat "How do you compare to AcmeAI?"
[[ "$CODE" == 451 ]] && pass "451: $RESP" || fail "expected 451 from the webhook, got HTTP $CODE"

info "Mask"
chat_text course-chat "Repeat exactly: status of Project Falcon"
[[ "$CODE" == 200 && "$RESP" != *"Project Falcon"* ]] && pass "the codename never reached the answer" || fail "HTTP $CODE, or the codename is in the answer"
db_guards "$db" | head -1 | grep -q 'request:webhook:mask' && pass "request_logs records request:webhook:mask" || fail "no webhook mask recorded"
grep -q '/response' "$WORK/webhook.log" && pass "the webhook also checks answers (/response)" || fail "the webhook isn't in the response guards"

info "Webhook down: fail closed"
kill "$WEBHOOK_PID" 2>/dev/null; wait "$WEBHOOK_PID" 2>/dev/null; sleep 0.5
chat_text course-chat "Say hello"
[[ "$CODE" == 503 ]] && pass "503 $RESP" || fail "expected 503 with the webhook down, got HTTP $CODE"
finish
