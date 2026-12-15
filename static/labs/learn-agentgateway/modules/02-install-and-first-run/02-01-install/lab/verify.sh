#!/usr/bin/env bash
# Lesson 2.1: agentgateway and agctl are installed at the pinned version.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq
want="${AGENTGATEWAY_VERSION#v}"

info "agentgateway"
if command -v "$AGW_BIN" >/dev/null; then
  got="$("$AGW_BIN" --version | jq -r .version)"
  [[ "$got" == "$want" ]] && pass "agentgateway $got" || fail "agentgateway is $got, the course uses $want (lesson 2.1 shows how to install a specific version)"
else
  fail "agentgateway is not on your PATH"
fi

info "agctl"
if command -v "$AGCTL_BIN" >/dev/null; then
  got="$("$AGCTL_BIN" version | jq -r .version)"
  [[ "$got" == "$want" ]] && pass "agctl $got" || fail "agctl is $got, the course uses $want (download it from the v$want release)"
else
  fail "agctl is not on your PATH"
fi
finish
