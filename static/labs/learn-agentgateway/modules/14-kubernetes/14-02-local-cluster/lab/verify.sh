#!/usr/bin/env bash
# Lesson 14.2: Kind cluster learn-agw exists and its node is Ready.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Cluster $KIND_CLUSTER"
k8s_cluster
ctx="$(kubectl config current-context)"
[[ "$ctx" == "kind-${KIND_CLUSTER}" ]] && pass "context is $ctx" || fail "context is $ctx, expected kind-${KIND_CLUSTER}"
ready="$(kubectl get nodes --no-headers | awk '$2=="Ready"{n++} END{print n+0}')"
[[ "$ready" -ge 1 ]] && pass "$ready node(s) Ready" || fail "no Ready node. Run: kubectl get nodes"
finish
