# Lab 14.5: An HTTP route

**Goal:** a request to the proxy comes back from the echo Service.

Requires the Gateway from lesson 14.4.

## Steps

1. Apply the echo Deployment, Service and HTTPRoute.

   ```sh
   kubectl apply -f modules/14-kubernetes/manifests/echo.yaml
   kubectl apply -f modules/14-kubernetes/manifests/echo-route.yaml
   kubectl describe httproute echo -n agentgateway-system
   ```

   Expected: `Accepted` is `True`.

2. Port-forward the proxy Service and call `/echo`.

   ```sh
   kubectl -n agentgateway-system port-forward svc/agentgateway-proxy 18080:80
   ```

   In another terminal:

   ```sh
   curl -s "http://127.0.0.1:18080/echo?msg=learn-agentgateway"
   ```

   Expected: the body contains `learn-agentgateway`.

## Check your work

```sh
modules/14-kubernetes/14-05-http-route/lab/verify.sh
```

The check uses local port **18081** so it can run while your own forward holds 18080.
