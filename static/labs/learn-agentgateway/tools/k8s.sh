# Shared helpers for the module 14 labs. Source after tools/lib.sh.
# Cluster name, tool versions and the Kind node image come from versions.env.

k8s_need() {
  need docker kubectl helm kind
  if ! docker info >/dev/null 2>&1; then
    echo "Docker is installed but not running, or this user cannot talk to it."
    echo "Start Docker, then run this lab again."
    exit 2
  fi
  # Some hosts keep an old iptables-legacy FORWARD policy of DROP while
  # dockerd programs nftables. Kind nodes then cannot pull images. Say so
  # before Helm waits out its timeout.
  if command -v iptables-legacy >/dev/null 2>&1 \
    && sudo -n iptables-legacy -S FORWARD 2>/dev/null | grep -q '^-P FORWARD DROP'; then
    echo "iptables-legacy FORWARD policy is DROP, so containers cannot reach the network."
    echo "Run: sudo iptables-legacy -P FORWARD ACCEPT"
    exit 2
  fi
}

k8s_context() {
  kubectl config use-context "kind-${KIND_CLUSTER}" >/dev/null
}

k8s_cluster() {
  k8s_need
  if ! kind get clusters 2>/dev/null | grep -qx "$KIND_CLUSTER"; then
    info "Creating Kind cluster $KIND_CLUSTER"
    sed "s#KIND_NODE_IMAGE#${KIND_NODE_IMAGE}#" \
      "$REPO_ROOT/modules/14-kubernetes/manifests/kind-config.yaml" >"$WORK/kind.yaml"
    kind create cluster --name "$KIND_CLUSTER" --config "$WORK/kind.yaml" --wait 180s || exit 1
  else
    info "Kind cluster $KIND_CLUSTER already exists"
  fi
  k8s_context
  kubectl wait --for=condition=Ready node --all --timeout=180s || exit 1
}

k8s_standalone() {
  k8s_cluster
  kubectl create namespace agw-standalone --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade -i agentgateway-standalone \
    oci://cr.agentgateway.dev/charts/agentgateway-standalone \
    --namespace agw-standalone \
    --version "$AGENTGATEWAY_VERSION" \
    --set namespaceOverride=agw-standalone \
    -f "$REPO_ROOT/modules/14-kubernetes/manifests/standalone-values.yaml" \
    --wait --timeout 10m || exit 1
}

k8s_control_plane() {
  k8s_cluster
  info "Gateway API $GATEWAY_API_VERSION"
  kubectl apply --server-side --force-conflicts \
    -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml" || exit 1
  info "agentgateway CRDs and control plane $AGENTGATEWAY_VERSION"
  helm upgrade -i agentgateway-crds \
    oci://cr.agentgateway.dev/charts/agentgateway-crds \
    --create-namespace --namespace agentgateway-system \
    --version "$AGENTGATEWAY_VERSION" || exit 1
  helm upgrade -i agentgateway \
    oci://cr.agentgateway.dev/charts/agentgateway \
    --namespace agentgateway-system \
    --version "$AGENTGATEWAY_VERSION" \
    --set controller.image.pullPolicy=IfNotPresent \
    --wait --timeout 10m || exit 1
  kubectl apply -f "$REPO_ROOT/modules/14-kubernetes/manifests/gateway.yaml"
  k8s_wait_gateway || exit 1
  # Programmed means the controller accepted the Gateway. The proxy pod still
  # has to connect to xDS and open port 80 before a port-forward can succeed.
  kubectl -n agentgateway-system rollout status deploy/agentgateway-proxy --timeout=180s || exit 1
}

k8s_wait_gateway() {
  local i ok
  for i in $(seq 1 90); do
    ok="$(kubectl get gateway agentgateway-proxy -n agentgateway-system -o json 2>/dev/null | python3 -c '
import json, sys
try:
    g = json.load(sys.stdin)
except Exception:
    print("no")
    raise SystemExit
conds = (g.get("status") or {}).get("conditions") or []
ok = any(c.get("type") in ("Programmed", "Accepted") and c.get("status") == "True" for c in conds)
print("yes" if ok else "no")
' || echo no)"
    [[ "$ok" == yes ]] && return 0
    sleep 2
  done
  echo "Gateway agentgateway-proxy was not accepted."
  kubectl get gateway -n agentgateway-system -o yaml || true
  kubectl get pods -n agentgateway-system || true
  exit 1
}

k8s_wait_route() {
  local name=$1 i ok
  for i in $(seq 1 60); do
    ok="$(kubectl get httproute "$name" -n agentgateway-system -o json 2>/dev/null | python3 -c '
import json, sys
try:
    r = json.load(sys.stdin)
except Exception:
    print("no")
    raise SystemExit
parents = (r.get("status") or {}).get("parents") or []
ok = False
for p in parents:
    for c in p.get("conditions") or []:
        if c.get("type") in ("Accepted", "ResolvedRefs") and c.get("status") == "True":
            ok = True
print("yes" if ok else "no")
' || echo no)"
    [[ "$ok" == yes ]] && return 0
    sleep 2
  done
  echo "HTTPRoute $name was not accepted."
  kubectl describe httproute "$name" -n agentgateway-system || true
  exit 1
}

# k8s_forward <namespace> <resource> <local-port> <remote-port>
# resource is a kubectl port-forward target, such as deploy/name or svc/name.
k8s_forward() {
  local ns=$1 resource=$2 local_port=$3 remote_port=$4 i code
  port_free "$local_port"
  kubectl -n "$ns" port-forward "$resource" "${local_port}:${remote_port}" >"$WORK/pf-${local_port}.log" 2>&1 &
  PIDS+=($!)
  for i in $(seq 1 50); do
    code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 1 "http://127.0.0.1:${local_port}/" || true)"
    [[ "$code" != "000" ]] && return 0
    sleep 0.2
  done
  echo "port-forward to $resource did not open local port $local_port"
  cat "$WORK/pf-${local_port}.log" || true
  exit 1
}

# IP of the host as seen from pods on the Kind network.
k8s_host_ip() {
  # Kind's docker network lists IPv6 first. Ollama is IPv4, and an unbracketed
  # IPv6 address is not a valid URL host.
  docker network inspect kind -f '{{json .IPAM.Config}}' | python3 -c '
import json, sys
gateways = [c.get("Gateway") or "" for c in json.load(sys.stdin)]
v4 = [g for g in gateways if g and ":" not in g]
print(v4[0] if v4 else "")
'
}
