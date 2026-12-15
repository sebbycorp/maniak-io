#!/usr/bin/env bash
# Lesson 14.3: standalone Helm release is ready and its config listens on 4000.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"

info "Standalone chart $AGENTGATEWAY_VERSION"
k8s_standalone
kubectl -n agw-standalone rollout status deploy/agentgateway-standalone --timeout=180s
pass "agentgateway-standalone is rolled out"

cfg="$(kubectl get configmap agentgateway-standalone-config -n agw-standalone -o jsonpath='{.data.config\.yaml}')"
grep -q 'port: 4000' <<<"$cfg" && pass "rendered config listens on port 4000" || fail "rendered config has no port 4000: $cfg"
grep -q 'mode: file' <<<"$cfg" && pass "storage mode is file (readonly, no database)" || fail "expected storage.mode file"

info "Admin UI"
k8s_forward agw-standalone deploy/agentgateway-standalone 15150 15000
code="$(http_code http://127.0.0.1:15150/ui/)"
[[ "$code" == 200 ]] && pass "UI on the admin port returned $code" || fail "UI returned $code"
finish
