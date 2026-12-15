#!/usr/bin/env bash
# Lesson 2.3: a gateway on 4000 routes to the echo backend on 8000.
# Usage: verify.sh [your-config.yaml]   (default: this lab's end/config.yaml)
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
cfg="$(config_arg "$(cd "$(dirname "$0")" && pwd)/end/config.yaml" "${1:-}")"

info "Validate $cfg"
"$AGW_BIN" -f "$cfg" --validate-only >/dev/null 2>&1 && pass "config is valid" || fail "config is not valid: run agentgateway -f $cfg --validate-only"

info "Route traffic"
start_echo 8000
start_agw "$cfg"
body="$(curl -s --max-time 5 localhost:4000/get)"
[[ "$(jq -r .path <<<"$body" 2>/dev/null)" == /get ]] && pass "GET /get through the gateway reached the echo backend" || fail "GET localhost:4000/get did not reach the echo backend"
grep -q 'http.status=200' "$WORK/agw.log" && pass "the gateway logged the request with status 200" || fail "no request line with status 200 in the gateway log"

info "Break it: backend down"
kill "${PIDS[0]}" 2>/dev/null; wait "${PIDS[0]}" 2>/dev/null
[[ "$(http_code localhost:4000/get)" == 503 ]] && pass "backend down returns 503" || fail "expected 503 when the backend is down"
grep -q 'reason=UpstreamFailure' "$WORK/agw.log" && pass "the log explains why: UpstreamFailure" || fail "expected reason=UpstreamFailure in the log"
finish
