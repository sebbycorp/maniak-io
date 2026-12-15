# Lab 14.4: The control plane

**Goal:** Gateway API, the agentgateway CRDs and the controller are installed, and
`agentgateway-proxy` is Accepted.

Requires the Kind cluster from lesson 14.2. The standalone release from 14.3 can
stay in `agw-standalone`.

## Steps

1. Install Gateway API `v1.7.0`, then both charts at the pinned agentgateway version.

   ```sh
   . ./versions.env
   kubectl apply --server-side --force-conflicts \
     -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml"
   helm upgrade -i agentgateway-crds \
     oci://cr.agentgateway.dev/charts/agentgateway-crds \
     --create-namespace --namespace agentgateway-system \
     --version "$AGENTGATEWAY_VERSION"
   helm upgrade -i agentgateway \
     oci://cr.agentgateway.dev/charts/agentgateway \
     --namespace agentgateway-system \
     --version "$AGENTGATEWAY_VERSION" \
     --wait --timeout 10m
   ```

2. Create the Gateway.

   ```sh
   kubectl apply -f modules/14-kubernetes/manifests/gateway.yaml
   kubectl get gateway -n agentgateway-system
   ```

   Expected: `Accepted` or `Programmed` is `True`.

## Check your work

```sh
modules/14-kubernetes/14-04-control-plane/lab/verify.sh
```
