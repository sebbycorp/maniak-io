# Shared helpers for lab verify scripts. Source it from a verify.sh:
#   . "$(git rev-parse --show-toplevel)/tools/lib.sh"
#
# Every check prints PASS or FAIL. The script exits non-zero if any check failed.

set -uo pipefail

REPO_ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"
# shellcheck disable=SC1091
. "$REPO_ROOT/versions.env"
# Course settings (provider, model, SESSION_KEY). Optional for Part I labs.
if [[ -f "$REPO_ROOT/.env" ]]; then set -a; . "$REPO_ROOT/.env"; set +a; fi

AGW_BIN="${AGW_BIN:-agentgateway}"
AGCTL_BIN="${AGCTL_BIN:-agctl}"
FAILS=0
WORK="$(mktemp -d)"
PIDS=()

cleanup() {
  for pid in "${PIDS[@]:-}"; do [[ -n "$pid" ]] && kill "$pid" 2>/dev/null; done
  wait 2>/dev/null
  rm -rf "$WORK"
}
trap cleanup EXIT

pass() { printf '  \033[32mPASS\033[0m %s\n' "$*"; }
fail() { printf '  \033[31mFAIL\033[0m %s\n' "$*"; FAILS=$((FAILS + 1)); }
info() { printf '\n%s\n' "$*"; }

need() {
  for c in "$@"; do
    command -v "$c" >/dev/null 2>&1 || { echo "Missing tool: $c (see lesson 0.3)"; exit 2; }
  done
}

port_free() {
  local port=$1
  if curl -s -o /dev/null --max-time 1 "http://127.0.0.1:$port/" 2>/dev/null; then
    echo "Port $port is already in use. Stop whatever is running there (lsof -i :$port) and try again."
    exit 2
  fi
}

# A valid session key for test runs, so the gateway never writes one into a config.
session_key() {
  if [[ "${SESSION_KEY:-}" =~ ^[0-9a-fA-F]{64}$ ]]; then echo "$SESSION_KEY"; else openssl rand -hex 32; fi
}

# start_echo [port]: the course echo backend
start_echo() {
  local port=${1:-8000}
  port_free "$port"
  python3 "$REPO_ROOT/tools/echo.py" "$port" >"$WORK/echo-$port.log" 2>&1 &
  PIDS+=($!)
  for _ in $(seq 1 30); do
    curl -s -o /dev/null --max-time 1 "http://127.0.0.1:$port/" && return 0
    sleep 0.2
  done
  echo "Echo backend did not start on port $port"; exit 2
}

# start_agw <config> [workdir]: run the gateway from workdir (default: a temp dir) and
# wait until it reports ready. The log goes to $WORK/agw.log.
start_agw() {
  local cfg=$1 dir=${2:-$WORK/run}
  port_free 4000
  mkdir -p "$dir"
  ( cd "$dir" && SESSION_KEY="$(session_key)" exec "$AGW_BIN" -f "$cfg" ) >"$WORK/agw.log" 2>&1 &
  AGW_PID=$!
  PIDS+=("$AGW_PID")
  for _ in $(seq 1 50); do
    [[ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 1 http://127.0.0.1:15021/healthz/ready)" == 200 ]] && return 0
    kill -0 "$AGW_PID" 2>/dev/null || break
    sleep 0.2
  done
  echo "agentgateway did not become ready. Its log:"; tail -20 "$WORK/agw.log"; exit 1
}

stop_agw() {
  kill "${AGW_PID:-}" 2>/dev/null
  wait "${AGW_PID:-}" 2>/dev/null
  for _ in $(seq 1 50); do
    curl -s -o /dev/null --max-time 1 http://127.0.0.1:15021/healthz/ready || return 0
    sleep 0.2
  done
}

# http_code <url>
http_code() { curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$1"; }

# Resolve the config to check: the argument if given, else the lesson's reference solution.
config_arg() {
  local default=$1 given=${2:-}
  if [[ -n "$given" ]]; then
    [[ -f "$given" ]] || { echo "No such file: $given"; exit 2; }
    (cd "$(dirname "$given")" && echo "$PWD/$(basename "$given")")
  else
    echo "$default"
  fi
}

finish() {
  echo
  if (( FAILS == 0 )); then printf '\033[32mAll checks passed.\033[0m\n'; exit 0; fi
  printf '\033[31m%d check(s) failed.\033[0m\n' "$FAILS"; exit 1
}

# ---- LLM helpers (Part II) ---------------------------------------------------

# A config that references an unset variable won't start ("environment variable not
# found"), so make sure every provider key exists, even if empty.
export OPENAI_API_KEY="${OPENAI_API_KEY:-}" ANTHROPIC_API_KEY="${ANTHROPIC_API_KEY:-}"
export OPENAI_MODEL="${OPENAI_MODEL:-}" ANTHROPIC_MODEL="${ANTHROPIC_MODEL:-}"

COURSE_PROVIDER="${COURSE_PROVIDER:-ollama}"
COURSE_MODEL="${COURSE_MODEL:-$OLLAMA_MODEL}"
COURSE_MODEL_SMALL="${COURSE_MODEL_SMALL:-$OLLAMA_MODEL_SMALL}"
export COURSE_PROVIDER COURSE_MODEL COURSE_MODEL_SMALL

# path_config <dir>: the config for your path, e.g. end/config.ollama.yaml
path_config() { echo "$1/config.$COURSE_PROVIDER.yaml"; }

# The model name to request on your path for configs that use exact or "*" names.
path_model() { echo "$COURSE_MODEL"; }

# provider_ready <provider>: is this provider usable from here? (Ollama running, or key set)
provider_ready() {
  case "$1" in
    ollama) curl -s -o /dev/null --max-time 2 "${OLLAMA_URL}/api/version" ;;
    openai) [[ -n "${OPENAI_API_KEY:-}" ]] ;;
    anthropic) [[ -n "${ANTHROPIC_API_KEY:-}" ]] ;;
    *) return 1 ;;
  esac
}

require_provider() {
  provider_ready "$COURSE_PROVIDER" && return 0
  case "$COURSE_PROVIDER" in
    ollama) echo "Ollama is not running at $OLLAMA_URL. Start it, or set COURSE_PROVIDER in .env (lesson 0.2)." ;;
    openai) echo "OPENAI_API_KEY is empty in .env (lesson 0.2)." ;;
    anthropic) echo "ANTHROPIC_API_KEY is empty in .env (lesson 0.2)." ;;
    *) echo "COURSE_PROVIDER must be ollama, openai or anthropic." ;;
  esac
  exit 2
}

# llm_post <path> <json>: POST to the gateway. Sets RESP (body) and CODE (status).
llm_post() {
  local out
  out="$(curl -s --max-time 180 -w '\n%{http_code}' "http://localhost:4000$1" -H 'content-type: application/json' -d "$2")"
  CODE="${out##*$'\n'}"
  RESP="${out%$'\n'*}"
}

# chat_json <model> [stream]: an OpenAI chat request body
chat_json() {
  local s=""; [[ "${2:-}" == stream ]] && s=',"stream":true'
  printf '{"model":"%s","max_tokens":60,"messages":[{"role":"user","content":"Reply with one word: ready"}]%s}' "$1" "$s"
}

# db_rows <db>: request_logs rows with a status, provider and token count, newest first
db_rows() {
  python3 - "$1" <<'PY'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1])
for r in c.execute("select http_status, coalesce(gen_ai_provider_name,''), coalesce(gen_ai_request_model,''), coalesce(input_tokens,0), coalesce(output_tokens,0) from request_logs order by started_at desc"):
    print("|".join(map(str, r)))
PY
}

# db_guards <db>: one line per request, newest first: "status|phase:guard:action,..."
db_guards() {
  python3 - "$1" <<'PY'
import json, sqlite3, sys
c = sqlite3.connect(sys.argv[1])
for status, attrs in c.execute("select http_status, attributes_json from request_logs order by started_at desc"):
    g = json.loads(attrs or "{}").get("agw.ai.guardrails") or []
    print(f"{status}|" + ",".join(f"{x.get('phase')}:{x.get('guard')}:{x.get('action')}" for x in g))
PY
}

# chat_text <model> <prompt>: POST a chat completion with this prompt (sets RESP and CODE)
chat_text() {
  llm_post /v1/chat/completions "$(python3 -c 'import json,sys; print(json.dumps({"model": sys.argv[1], "max_tokens": 120, "messages": [{"role": "user", "content": sys.argv[2]}]}))' "$1" "$2")"
}

# start_webhook <script> [port]: run a guardrail webhook in the background
start_webhook() {
  local script=$1 port=${2:-8100}
  port_free "$port"
  python3 "$script" "$port" >"$WORK/webhook.log" 2>&1 &
  WEBHOOK_PID=$!; PIDS+=("$WEBHOOK_PID")
  for _ in $(seq 1 30); do grep -q listening "$WORK/webhook.log" 2>/dev/null && return 0; sleep 0.2; done
  echo "webhook did not start: $(cat "$WORK/webhook.log")"; exit 2
}

# db_last_model <db>: the real model (gen_ai_request_model) of the newest request, or "-"
db_last_model() {
  python3 - "$1" <<'PY'
import sqlite3, sys
r = sqlite3.connect(sys.argv[1]).execute("select coalesce(gen_ai_request_model, '-') from request_logs order by started_at desc limit 1").fetchone()
print(r[0] if r else "-")
PY
}

# start_guardrail_webhook <config>: start the Module 5 webhook if the config uses it
start_guardrail_webhook() {
  grep -q 'host: localhost:8100' "$1" && start_webhook "$REPO_ROOT/modules/05-guardrails/05-03-webhook/lab/policy_webhook.py" 8100
  return 0
}
