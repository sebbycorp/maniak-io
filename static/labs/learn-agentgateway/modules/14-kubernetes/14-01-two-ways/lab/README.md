# Lab 14.1: Two ways to run it

**Goal:** the binary on your PATH is the release this module teaches.

You do not need a cluster yet. The next lesson creates one.

## Steps

1. From the repo root, confirm the pin and the binary agree:

   ```sh
   . ./versions.env
   echo "$AGENTGATEWAY_VERSION"
   agentgateway --version
   ```

   Expected: `AGENTGATEWAY_VERSION` is `v1.8.1`, and the JSON field `"version"` is
   `1.8.1`.

2. Read the version block once. You want `"build_target"` ending in `musl` on Linux
   or macOS. That is a static binary, the same one the Kubernetes images run.

## Check your work

```sh
modules/14-kubernetes/14-01-two-ways/lab/verify.sh
```
