#!/usr/bin/env bash
# Checks the course toolkit (lesson 0.3). Prints what's missing and how to get it.
. "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)/tools/lib.sh"

check() { # name, command, hint, required(yes/no)
  if command -v "$2" >/dev/null 2>&1; then pass "$1"; elif [[ $4 == yes ]]; then fail "$1 is missing: $3"; else printf '  \033[33mSKIP\033[0m %s (optional, needed later: %s)\n' "$1" "$3"; fi
}

info "Required now"
check git git "https://git-scm.com/downloads" yes
check curl curl "install curl with your package manager" yes
check jq jq "brew install jq / apt install jq" yes
check python3 python3 "https://www.python.org/downloads/" yes
check openssl openssl "brew install openssl / apt install openssl" yes
check sqlite3 sqlite3 "brew install sqlite / apt install sqlite3" yes

info "Needed later"
check node node "Node.js 20+ for MCP servers (Part III): https://nodejs.org" no
check docker docker "Docker for Kind (Module 14) and for Grafana (Module 7): https://docs.docker.com/get-docker/" no
check kubectl kubectl "Module 14: tools/setup-k8s.sh" no
check helm helm "Module 14: tools/setup-k8s.sh" no
check kind kind "Module 14: tools/setup-k8s.sh" no
check uv uv "uv for the Python agents (Part III): https://docs.astral.sh/uv/" no

info "Course settings (.env)"
if [[ -f "$REPO_ROOT/.env" ]]; then
  pass ".env exists"
  case "${COURSE_PROVIDER:-}" in
    ollama|openai|anthropic) pass "COURSE_PROVIDER=$COURSE_PROVIDER" ;;
    *) fail "set COURSE_PROVIDER in .env to ollama, openai or anthropic (lesson 0.2)" ;;
  esac
  [[ "${SESSION_KEY:-}" =~ ^[0-9a-fA-F]{64}$ ]] && pass "SESSION_KEY is set" || fail "add a session key: echo \"SESSION_KEY=\$(openssl rand -hex 32)\" >> .env"
  git -C "$REPO_ROOT" check-ignore -q .env && pass ".env is ignored by git" || fail ".env is NOT ignored by git. Don't commit it."
else
  fail "no .env yet: cp .env.example .env"
fi
finish
