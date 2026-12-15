#!/usr/bin/env bash
# Lesson 14.4: control plane is installed and the Gateway is accepted.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Control plane $AGENTGATEWAY_VERSION"
k8s_control_plane
pass "Gateway agentgateway-proxy is accepted"

class="$(kubectl get gatewayclass agentgateway -o jsonpath='{.spec.controllerName}' 2>/dev/null || true)"
[[ -n "$class" ]] && pass "GatewayClass agentgateway controller is $class" || fail "GatewayClass agentgateway is missing"
pods="$(kubectl get pods -n agentgateway-system --no-headers 2>/dev/null | awk '$3=="Running"{n++} END{print n+0}')"
[[ "$pods" -ge 1 ]] && pass "$pods pod(s) Running in agentgateway-system" || fail "no Running pod in agentgateway-system"
finish
