#!/usr/bin/env bash
# Lesson 2.4: the UI is served on the gateway port as well as the admin port.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl python3
cfg="$(config_arg "$(cd "$(dirname "$0")" && pwd)/end/config.yaml" "${1:-}")"

start_echo 8000
start_agw "$cfg"
info "UI"
# Check for the UI's HTML page: without ui:, the catch-all echo route answers /ui/ with JSON.
ctype="$(curl -s -o /dev/null -w '%{content_type}' --max-time 5 http://localhost:4000/ui/)"
[[ "$ctype" == text/html* ]] && pass "UI on http://localhost:4000/ui/ (ui: gateways: default)" || fail "port 4000 doesn't serve the UI (got ${ctype:-nothing}): add 'ui: { gateways: default }'"
[[ "$(http_code http://localhost:15000/ui/)" == 200 ]] && pass "UI on the admin port, http://localhost:15000/ui/" || fail "UI is not on port 15000"
grep -q 'serving UI at http://localhost:4000/ui' "$WORK/agw.log" && pass "the log says where the UI is" || fail "expected 'serving UI at http://localhost:4000/ui' in the log"
info "Echo route still works"
[[ "$(http_code http://localhost:4000/get)" == 200 ]] && pass "GET /get returns 200" || fail "GET /get should still return 200"
finish
