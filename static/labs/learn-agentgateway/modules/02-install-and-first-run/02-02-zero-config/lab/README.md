# Lab 2.2: Zero-config start

**Goal:** see what agentgateway generates when you give it no config.

## Steps

1. Run it with no arguments:
   ```sh
   agentgateway
   ```

2. Find these lines in the log:
   - `generated a session key and wrote it to config.session.key; we recommend setting SESSION_KEY instead`, with the config file `path=`
   - `request log database schema is ready`
   - `serving UI at http://localhost:4000/ui`
   - `listener established address=127.0.0.1:15000 component="admin"`
   - `started bind bind="bind/4000"`

3. Open the config file from the `path=` in the log. It's in `~/Library/Application Support/agentgateway/`
   on a Mac, or `~/.config/agentgateway/` on Linux. It contains:
   - `config.database.url`: a SQLite file next to the config
   - `config.session.key`: the generated key, marked "Auto-generated"
   - `gateways.default.port: 4000`
   - `ui.gateways: default`

4. Open http://localhost:4000/ui/ and note the warning: **UI is exposed without authentication**.

5. Stop it with Ctrl+C.

> From the next lab on, `SESSION_KEY` from your `.env` keeps the gateway from writing a
> key into your config. Load it with `set -a; source .env; set +a`.

## Check your work

```sh
modules/02-install-and-first-run/02-02-zero-config/lab/verify.sh
```
This runs the gateway in a throwaway home folder, so it never touches your real config.
