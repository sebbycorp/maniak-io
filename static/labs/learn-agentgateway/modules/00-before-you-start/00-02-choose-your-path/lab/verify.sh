#!/usr/bin/env bash
# Lesson 0.2: your chosen model answers a request directly (no gateway yet).
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl jq
provider="${COURSE_PROVIDER:-ollama}"
model="${COURSE_MODEL:-$OLLAMA_MODEL}"
prompt='{"role":"user","content":"Reply with one word: ready"}'

info "Path: $provider, model: $model"
case "$provider" in
  ollama)
    curl -s --max-time 3 "$OLLAMA_URL/api/version" >/dev/null && pass "Ollama is running at $OLLAMA_URL" || { fail "Ollama is not running. Start the Ollama app, or run: ollama serve"; finish; }
    for m in "$model" "${COURSE_MODEL_SMALL:-$OLLAMA_MODEL_SMALL}"; do
      curl -s "$OLLAMA_URL/api/tags" | jq -e --arg m "$m" '.models[].name | select(. == $m)' >/dev/null && pass "$m is pulled" || fail "$m is not pulled: ollama pull $m"
    done
    resp="$(curl -s --max-time 120 "$OLLAMA_URL/v1/chat/completions" -H 'content-type: application/json' -d "{\"model\":\"$model\",\"messages\":[$prompt]}")" ;;
  openai)
    [[ -n "${OPENAI_API_KEY:-}" ]] || { fail "OPENAI_API_KEY is empty in .env"; finish; }
    resp="$(curl -s --max-time 60 https://api.openai.com/v1/chat/completions -H 'content-type: application/json' -H "authorization: Bearer $OPENAI_API_KEY" -d "{\"model\":\"$model\",\"messages\":[$prompt]}")" ;;
  anthropic)
    [[ -n "${ANTHROPIC_API_KEY:-}" ]] || { fail "ANTHROPIC_API_KEY is empty in .env"; finish; }
    resp="$(curl -s --max-time 60 https://api.anthropic.com/v1/messages -H 'content-type: application/json' -H "x-api-key: $ANTHROPIC_API_KEY" -H 'anthropic-version: 2023-06-01' -d "{\"model\":\"$model\",\"max_tokens\":20,\"messages\":[$prompt]}")" ;;
  *) fail "COURSE_PROVIDER must be ollama, openai or anthropic"; finish ;;
esac

tokens="$(jq -r '(.usage.total_tokens // ((.usage.input_tokens // 0) + (.usage.output_tokens // 0))) // empty' <<<"$resp" 2>/dev/null)"
if [[ -n "$tokens" && "$tokens" != 0 ]]; then
  pass "the model answered and reported token usage ($tokens tokens)"
else
  fail "no usable answer. The provider said: $(jq -r '.error.message // .error // .' <<<"$resp" 2>/dev/null | head -c 300)"
fi
finish
