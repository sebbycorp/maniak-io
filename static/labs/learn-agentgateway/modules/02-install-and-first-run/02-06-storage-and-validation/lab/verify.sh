#!/usr/bin/env bash
# Lesson 2.6: validation, and where agctl changes go in file and hybrid storage modes.
# Usage: verify.sh [your-config.yaml]
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"
need curl python3
lab="$(cd "$(dirname "$0")" && pwd)"
cfg="$(config_arg "$lab/end/config.yaml" "${1:-}")"

info "Validation"
"$AGW_BIN" -f "$cfg" --validate-only 2>&1 | grep -q 'Configuration is valid' && pass "your config is valid" || fail "your config is not valid"
out="$("$AGW_BIN" -f "$lab/broken.yaml" --validate-only 2>&1)"
grep -q 'expected u16' <<<"$out" && pass "a wrong type is caught before startup: ${out#Error: }" || fail "expected broken.yaml to fail validation"
if [[ "${SESSION_KEY:-}" =~ ^[0-9a-fA-F]{64}$ ]]; then pass "SESSION_KEY in .env is 64 hex characters"; else fail "set SESSION_KEY in .env: echo \"SESSION_KEY=\$(openssl rand -hex 32)\" >> .env"; fi

if command -v "$AGCTL_BIN" >/dev/null; then
  start_echo 8000
  info "File mode: agctl writes into config.yaml"
  mkdir -p "$WORK/file/data"; cp "$cfg" "$WORK/file/config.yaml"
  start_agw "$WORK/file/config.yaml" "$WORK/file"
  "$AGCTL_BIN" standalone apply -f "$lab/model.yaml" >/dev/null 2>&1
  sleep 0.5
  grep -q 'provider: ollama' "$WORK/file/config.yaml" && pass "the model was written into the file" || fail "expected agctl apply to write an llm: block into the file"
  [[ "$(http_code http://localhost:15000/config_dump)" == 200 ]] && pass "config_dump is available on the admin port" || fail "config_dump is not reachable"
  stop_agw

  info "Hybrid mode: agctl writes into the database"
  mkdir -p "$WORK/hybrid/data"; cp "$lab/hybrid.yaml" "$WORK/hybrid/config.yaml"; cp "$lab/hybrid.yaml" "$WORK/hybrid.before"
  start_agw "$WORK/hybrid/config.yaml" "$WORK/hybrid"
  "$AGCTL_BIN" standalone apply -f "$lab/model.yaml" >/dev/null 2>&1
  sleep 0.5
  cmp -s "$WORK/hybrid/config.yaml" "$WORK/hybrid.before" && pass "the file is untouched" || fail "hybrid mode should not change the file"
  "$AGCTL_BIN" standalone get all 2>/dev/null | grep -q 'llama3.2:3b' && pass "agctl standalone get all lists the model from the database" || fail "the model is not in the database"
fi
finish
