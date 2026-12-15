#!/usr/bin/env bash
# Lesson 14.1: the binary matches the pin in versions.env. No cluster yet.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl

info "agentgateway $AGENTGATEWAY_VERSION"
got="$(agentgateway --version 2>/dev/null | sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | head -1 || true)"
[[ "v${got#v}" == "$AGENTGATEWAY_VERSION" ]] && pass "agentgateway $AGENTGATEWAY_VERSION" || fail "agentgateway is '${got:-missing}', expected $AGENTGATEWAY_VERSION. Run tools/setup.sh"
finish
