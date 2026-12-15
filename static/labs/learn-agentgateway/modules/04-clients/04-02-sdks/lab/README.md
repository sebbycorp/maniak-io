# Lab 4.2: The OpenAI and Anthropic SDKs

**Goal:** both Python SDKs reach `course-chat` through the gateway, with no provider key in the app.
No config change: use your lesson 3.2 config.

## Steps

1. Install the SDKs in a virtual environment at the repo root:
   ```sh
   python3 -m venv .venv
   .venv/bin/pip install openai anthropic
   ```

2. Read [`clients/openai_chat.py`](../../../../clients/openai_chat.py). The client is
   created with `base_url="http://localhost:4000/v1"` and a placeholder `api_key`.

3. Run it, then run it streaming:
   ```sh
   .venv/bin/python clients/openai_chat.py
   .venv/bin/python clients/openai_chat.py --stream
   ```
   Each ends with `[model: ..., N tokens]`.

4. Read and run [`clients/anthropic_chat.py`](../../../../clients/anthropic_chat.py).
   Its `base_url` has no `/v1`:
   ```sh
   .venv/bin/python clients/anthropic_chat.py
   ```

5. Without changing code, an existing app can use the gateway through environment variables:

   | SDK | Variable | Value |
   |---|---|---|
   | OpenAI | `OPENAI_BASE_URL` | `http://localhost:4000/v1` |
   | Anthropic | `ANTHROPIC_BASE_URL` | `http://localhost:4000` |

6. `agctl standalone logs` shows every request from both SDKs.

## Check your work

```sh
modules/04-clients/04-02-sdks/lab/verify.sh ~/agw-course/config.yaml
```
