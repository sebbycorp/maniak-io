# Lab 14.3: Standalone on Kubernetes

**Goal:** the standalone chart is running in `agw-standalone`, and the rendered config
listens on port 4000.

Requires the Kind cluster from lesson 14.2.

## Steps

1. Install the pinned chart. The values file sets the Service to `ClusterIP`, so `--wait` returns when the pod is ready. The chart default is `LoadBalancer`, and on Kind that address never arrives.

   ```sh
   . ./versions.env
   kubectl create namespace agw-standalone --dry-run=client -o yaml | kubectl apply -f -
   helm upgrade -i agentgateway-standalone \
     oci://cr.agentgateway.dev/charts/agentgateway-standalone \
     --namespace agw-standalone \
     --version "$AGENTGATEWAY_VERSION" \
     --set namespaceOverride=agw-standalone \
     -f modules/14-kubernetes/manifests/standalone-values.yaml \
     --wait
   ```

2. Read the config the chart rendered:

   ```sh
   kubectl get configmap agentgateway-standalone-config \
     -n agw-standalone -o jsonpath='{.data.config\.yaml}'
   echo
   ```

   Expected: `port: 4000` and `mode: file`.

3. Open the UI. Stop a local `agentgateway` first if it is using port 15000.

   ```sh
   kubectl -n agw-standalone port-forward deploy/agentgateway-standalone 15000:15000
   ```

   In another terminal: `curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:15000/ui/`
   Expected: `200`.

## Check your work

```sh
modules/14-kubernetes/14-03-standalone-helm/lab/verify.sh
```

The check uses local port **15150** so it does not collide with a port-forward you
already have on 15000.
