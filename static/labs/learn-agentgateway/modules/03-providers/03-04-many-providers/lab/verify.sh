#!/usr/bin/env bash
# Lesson 3.4: two or more providers behind one endpoint. Optional lesson: it needs two of
# Ollama, OPENAI_API_KEY (+ OPENAI_MODEL) and ANTHROPIC_API_KEY (+ ANTHROPIC_MODEL).
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq python3
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$lab/end/config.yaml" "${1:-}")"

declare -A model=([local]="$OLLAMA_MODEL" [openai]="${OPENAI_MODEL:-}" [anthropic]="${ANTHROPIC_MODEL:-}")
declare -A prov=([local]=ollama [openai]=openai [anthropic]=anthropic)
ready=()
for p in local openai anthropic; do
  provider_ready "${prov[$p]}" && [[ -n "${model[$p]}" ]] && ready+=("$p")
done
if (( ${#ready[@]} < 2 )); then
  echo "This lesson needs two providers. Ready here: ${ready[*]:-none}."
  echo "Set OPENAI_API_KEY + OPENAI_MODEL or ANTHROPIC_API_KEY + ANTHROPIC_MODEL in .env, or start Ollama."
  echo "It's optional: you can skip it and continue with Module 4."
  exit 0
fi

run="$WORK/run"; mkdir -p "$run/data"
start_echo 8000
start_agw "$cfg" "$run"
info "Providers: ${ready[*]}"
for p in "${ready[@]}"; do
  llm_post /v1/chat/completions "$(chat_json "$p/${model[$p]}")"
  [[ "$CODE" == 200 ]] && pass "$p/${model[$p]} answered" || fail "$p/${model[$p]}: HTTP $CODE $(head -c 200 <<<"$RESP")"
done
owners="$(curl -s localhost:4000/v1/models | jq -r '[.data[].owned_by] | unique | join(" ")')"
pass "/v1/models owners: $owners"
db="$(find "$run" -name '*.db' | head -1)"
n="$(db_rows "$db" | awk -F'|' '$1==200 && $2!="" {print $2}' | sort -u | wc -l)"
(( n >= 2 )) && pass "request_logs has traffic from $n providers" || fail "expected rows from at least 2 providers, found $n"
finish
