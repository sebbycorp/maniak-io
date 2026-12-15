#!/usr/bin/env bash
# Lesson 6.7 (optional): hybrid sends traffic to the local model first, with a cloud
# model as the backup. Needs Ollama plus OPENAI_API_KEY + OPENAI_MODEL or
# ANTHROPIC_API_KEY + ANTHROPIC_MODEL.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$lab/end/config.yaml" "${1:-}")"
vm=""
if provider_ready ollama; then
  if [[ -n "${OPENAI_API_KEY:-}" && -n "${OPENAI_MODEL:-}" ]]; then vm=hybrid
  elif [[ -n "${ANTHROPIC_API_KEY:-}" && -n "${ANTHROPIC_MODEL:-}" ]]; then vm=hybrid-claude; fi
fi
if [[ -z "$vm" ]]; then
  echo "This lesson needs Ollama running plus a cloud key and model in .env. It's optional: skip it."
  exit 0
fi
run="$WORK/run"; mkdir -p "$run/data"; db="$run/data/agw.db"
start_guardrail_webhook "$cfg"
start_echo 8000
start_agw "$cfg" "$run"
info "Local first ($vm)"
chat_text "$vm" "Reply with one word: ready"; got="$(db_last_model "$db")"
[[ "$CODE" == 200 && "$got" == llama3.2:3b ]] && pass "$vm answered from the local model ($got)" || fail "HTTP $CODE, model $got"
echo "  Now quit Ollama and send the request again: after one failed request, the cloud model answers."
finish
