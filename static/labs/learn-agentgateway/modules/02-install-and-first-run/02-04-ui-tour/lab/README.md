# Lab 2.4: The UI tour

**Goal:** serve the UI on the gateway port, and know where each page is.

Start from [`start/config.yaml`](start/config.yaml) (the end of lab 2.3).

## Steps

1. Add the UI to `config.yaml` and save:
   ```yaml
   ui:
     gateways: default
   ```
   The log shows `serving UI at http://localhost:4000/ui`.

   Without this block, the UI is only on the admin port (http://localhost:15000/ui/),
   and on port 4000 the echo route answers `/ui/` instead.

2. Open http://localhost:4000/ui/ and visit each page:

   | Menu | Pages | Used in |
   |---|---|---|
   | Home | Gateway overview, the authentication warning | here |
   | LLM | Models, Providers, Policies, Guardrails, Virtual API Keys, Costs, Analytics, Logs, Client Setup, Chat Playground | Part II |
   | MCP | Get started | Part III |
   | Traffic | Gateways, Routes | here: find the `echo` route |
   | Tools | CEL Playground, Raw Configuration | Part II onward |
   | Settings | UI policies, observability | Part IV |

3. Open **Tools → Raw Configuration** and compare it with your `config.yaml`.

The finished file is in [`end/config.yaml`](end/config.yaml).

## Check your work

```sh
modules/02-install-and-first-run/02-04-ui-tour/lab/verify.sh ~/agw-course/config.yaml
```
