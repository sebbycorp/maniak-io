#!/usr/bin/env bash
# Lesson 4.2: the OpenAI and Anthropic Python SDKs both reach course-chat through the gateway.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl python3
require_provider
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$(path_config "$lab/start")" "${1:-}")"

py="${PYTHON:-python3}"
[[ -z "${PYTHON:-}" && -x "$REPO_ROOT/.venv/bin/python" ]] && py="$REPO_ROOT/.venv/bin/python"
if ! "$py" -c 'import openai, anthropic' 2>/dev/null; then
  echo "The SDKs aren't installed. From the repo root:"
  echo "  python3 -m venv .venv && .venv/bin/pip install openai anthropic"
  exit 2
fi

run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"
export GATEWAY_URL=http://localhost:4000 GATEWAY_MODEL=course-chat
for client in "openai_chat.py" "openai_chat.py --stream" "anthropic_chat.py"; do
  # shellcheck disable=SC2086
  out="$("$py" "$REPO_ROOT/clients/"$client 2>&1)"
  if [[ $? -eq 0 && "$out" == *tokens]* ]]; then pass "clients/$client: $(tail -1 <<<"$out")"; else fail "clients/$client failed: $(tail -3 <<<"$out")"; fi
done
finish
