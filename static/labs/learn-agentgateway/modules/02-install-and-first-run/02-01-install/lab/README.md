# Lab 2.1: Install the binary

**Goal:** `agentgateway` and `agctl` installed at v1.8.1.

## Steps

1. Install agentgateway at the pinned version:
   ```sh
   curl -sL https://agentgateway.dev/install | bash -s -- --version v1.8.1
   ```
   It installs into `/usr/local/bin` and asks for your password.

2. Check it:
   ```sh
   agentgateway --version
   ```
   ```json
   {
     "version": "1.8.1",
     "rust_version": "1.100.0",
     "build_profile": "release",
     ...
   }
   ```

3. Install agctl from the same release. Pick the file for your machine:

   | Machine | File |
   |---|---|
   | Mac, Apple Silicon | `agctl-darwin-arm64` |
   | Linux, x86 | `agctl-linux-amd64` |
   | Linux, ARM | `agctl-linux-arm64` |

   ```sh
   curl -sLo agctl https://github.com/agentgateway/agentgateway/releases/download/v1.8.1/agctl-darwin-arm64
   chmod +x agctl
   sudo mv agctl /usr/local/bin/
   agctl version
   ```
   The output includes `"version":"1.8.1"`.

**Docker instead?** `docker run --rm cr.agentgateway.dev/agentgateway:v1.8.1 --version`

## Check your work

```sh
modules/02-install-and-first-run/02-01-install/lab/verify.sh
```
