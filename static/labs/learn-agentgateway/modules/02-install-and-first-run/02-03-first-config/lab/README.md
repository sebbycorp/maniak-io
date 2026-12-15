# Lab 2.3: Your first config.yaml

**Goal:** a gateway on port 4000 that routes to a test backend on port 8000.

## Steps

1. Make a working folder and load your settings:
   ```sh
   mkdir -p ~/agw-course && cd ~/agw-course
   set -a; source ~/learn-agentgateway/.env; set +a
   ```

2. In a second terminal, start the echo backend. It replies with the request it received:
   ```sh
   python3 ~/learn-agentgateway/tools/echo.py
   ```

3. Create `config.yaml`:
   ```yaml
   # yaml-language-server: $schema=https://agentgateway.dev/schema/config
   gateways:
     default:
       port: 4000
   routes:
   - name: echo
     backends:
     - host: 127.0.0.1:8000
   ```

4. Start the gateway:
   ```sh
   agentgateway -f config.yaml
   ```

5. Send a request:
   ```sh
   curl -s localhost:4000/get
   ```
   ```json
   {
     "method": "GET",
     "path": "/get",
     "headers": { "host": "localhost:4000", ... }
   }
   ```
   The gateway logs one line with `route=default/echo`, `endpoint=127.0.0.1:8000` and `http.status=200`.

6. Break it. Change the backend to `127.0.0.1:8999` and save. Routes reload live, so
   don't restart.
   ```sh
   curl -s -w '\nstatus=%{http_code}\n' localhost:4000/get
   ```
   You get `status=503`, and the log says `upstream call failed: Connect: Connection refused` with `reason=UpstreamFailure`.

7. Change it back to `8000` and save. The request returns 200 again.

The finished file is in [`end/config.yaml`](end/config.yaml).

## Check your work

```sh
modules/02-install-and-first-run/02-03-first-config/lab/verify.sh ~/agw-course/config.yaml
```
Stop your own gateway and echo backend first. The check starts its own on ports 4000 and 8000.
