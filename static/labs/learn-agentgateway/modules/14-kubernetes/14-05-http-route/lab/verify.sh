#!/usr/bin/env bash
# Lesson 14.5: an HTTPRoute sends /echo to the in-cluster echo Service.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Echo behind the Gateway"
k8s_control_plane
kubectl apply -f "$REPO_ROOT/modules/14-kubernetes/manifests/echo.yaml"
kubectl apply -f "$REPO_ROOT/modules/14-kubernetes/manifests/echo-route.yaml"
kubectl -n agentgateway-system rollout status deploy/echo --timeout=180s
k8s_wait_route echo
pass "HTTPRoute echo is accepted"

k8s_forward agentgateway-system svc/agentgateway-proxy 18081 80
body="$(curl -s --max-time 20 "http://127.0.0.1:18081/echo?msg=learn-agentgateway" || true)"
[[ "$body" == *learn-agentgateway* ]] && pass "proxy returned the echo body" || fail "unexpected body: ${body:0:200}"
finish
