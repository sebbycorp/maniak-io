#!/usr/bin/env bash
# Lesson 14.6: chat completions through the Gateway reach Ollama on the host.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
# shellcheck disable=SC1091
. "$REPO_ROOT/tools/k8s.sh"
need jq

info "LLM route to Ollama ($OLLAMA_MODEL_SMALL)"
k8s_control_plane
host="$(k8s_host_ip)"
[[ -n "$host" ]] && pass "Kind host address is $host" || fail "could not read the Kind network gateway"
if ! curl -sf --max-time 3 "http://${host}:11434/api/version" >/dev/null; then
  echo "Ollama is not reachable at http://${host}:11434."
  echo "Restart it with OLLAMA_HOST=0.0.0.0:11434 so the cluster can open a connection."
  fail "Ollama is not reachable from the Kind network"
  finish
fi
pass "Ollama answered at ${host}:11434"

rendered="$WORK/ollama.yaml"
sed -e "s/OLLAMA_IP/${host}/" -e "s/OLLAMA_MODEL/${OLLAMA_MODEL_SMALL}/" \
  "$REPO_ROOT/modules/14-kubernetes/manifests/ollama.yaml" >"$rendered"
kubectl apply -f "$rendered"
k8s_wait_route ollama
pass "HTTPRoute ollama is accepted"

k8s_forward agentgateway-system svc/agentgateway-proxy 18082 80
body="$(curl -s --max-time 180 -w '\n%{http_code}' "http://127.0.0.1:18082/v1/chat/completions" \
  -H 'content-type: application/json' \
  -d "{\"model\":\"${OLLAMA_MODEL_SMALL}\",\"max_tokens\":40,\"messages\":[{\"role\":\"user\",\"content\":\"Reply with one word: ready\"}]}")"
code="${body##*$'\n'}"
resp="${body%$'\n'*}"
if [[ "$code" == 200 ]] && jq -e '.usage.total_tokens > 0' <<<"$resp" >/dev/null; then
  pass "chat completion returned $(jq -r '.usage.total_tokens' <<<"$resp") tokens"
else
  fail "HTTP $code: $(head -c 300 <<<"$resp")"
fi
finish
