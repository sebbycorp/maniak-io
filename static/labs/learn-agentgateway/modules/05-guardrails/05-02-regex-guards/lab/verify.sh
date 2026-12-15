#!/usr/bin/env bash
# Lesson 5.2: regex guards reject credentials, mask email and card numbers, audit phone
# numbers, and mask SSNs in answers.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/end")" "${1:-}")"
run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"
db="$run/data/agw.db"

info "Reject: credentials"
chat_text course-chat "Debug this config: api_key=abc123"
[[ "$CODE" == 400 && "$(jq -r .error.code <<<"$RESP" 2>/dev/null)" == credentials_detected ]] && pass "400 credentials_detected, and the model never saw it" || fail "expected 400 credentials_detected, got HTTP $CODE: $(head -c 150 <<<"$RESP")"

info "Mask: email and card number"
chat_text course-chat "Repeat exactly: mail bob@example.com, card 4111 1111 1111 1111"
if [[ "$CODE" == 200 ]]; then
  grep -q 'bob@example.com\|4111 1111' <<<"$RESP" && fail "the answer contains the raw email or card number" || pass "the answer has no raw email or card number"
  db_guards "$db" | head -1 | grep -q 'request:regex:mask' && pass "request_logs records request:regex:mask" || fail "no mask decision recorded for the request"
else
  fail "HTTP $CODE: $(head -c 150 <<<"$RESP")"
fi

info "Audit: phone number"
chat_text course-chat "Call me at 415-555-0134"
[[ "$CODE" == 200 ]] && pass "the request went through (audit doesn't block)" || fail "HTTP $CODE"
db_guards "$db" | head -1 | grep -q 'request:regex:audit' && pass "request_logs records request:regex:audit" || fail "no audit decision recorded"

info "Response mask: SSN in the answer"
chat_text course-chat "Repeat exactly: the case number is 123-45-6789"
content="$(jq -r '.choices[0].message.content // empty' <<<"$RESP" 2>/dev/null)"
if [[ "$content" == *123-45-6789* ]]; then fail "the answer contains the raw SSN: add a response regex guard with builtin: ssn"
elif [[ "$content" == *"<SSN>"* ]]; then pass "the answer's SSN was masked: $content"
else echo "  SKIP the model didn't repeat the number, so the response guard had nothing to mask"; fi

info "Default rejection"
db_guards "$db" | grep -q 'reject' && pass "rejected requests are stored in request_logs" || fail "no rejected request in request_logs"
finish
