# Lab 14.2: A local cluster

**Goal:** Docker is running, the pinned CLIs are installed, and a Kind cluster named
`learn-agw` has one Ready node.

## Steps

1. Install Docker and start it. `docker info` should print the server section, not an
   error.

2. Install the CLIs. This is safe to run again.

   ```sh
   tools/setup-k8s.sh
   ```

3. Create the cluster the later labs reuse. The name and the node image come from
   `versions.env`. The config selects the nftables kube-proxy.

   ```sh
   . ./versions.env
   sed "s#KIND_NODE_IMAGE#${KIND_NODE_IMAGE}#" \
     modules/14-kubernetes/manifests/kind-config.yaml > /tmp/kind.yaml
   kind create cluster --name "$KIND_CLUSTER" --config /tmp/kind.yaml
   kubectl config current-context
   kubectl get nodes
   ```

   Expected context: `kind-learn-agw`. Expected node status: `Ready`.

## Check your work

```sh
modules/14-kubernetes/14-02-local-cluster/lab/verify.sh
```

The check creates the cluster if you skipped step 3. It does not delete a cluster.
