#!/usr/bin/env bash
# One-command setup for the course (lesson 0.3). Safe to run again: it skips what's done.
#
#   tools/setup.sh            install agentgateway + agctl to /usr/local/bin (asks for sudo)
#   tools/setup.sh --user     install them to ~/.local/bin instead (no sudo)
#   tools/setup.sh --no-models   skip the Ollama model downloads
#
# Then it creates .env, adds a session key, pulls your Ollama models and runs tools/doctor.sh.
set -euo pipefail

usage() {
  sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
}

USER_INSTALL=0
PULL_MODELS=1
for arg in "$@"; do
  case "$arg" in
    --user) USER_INSTALL=1 ;;
    --no-models) PULL_MODELS=0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $arg"; usage; exit 2 ;;
  esac
done

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
# shellcheck disable=SC1091
. "$REPO_ROOT/versions.env"
VERSION="$AGENTGATEWAY_VERSION"          # e.g. v1.8.1
RELEASES="https://github.com/agentgateway/agentgateway/releases/download/$VERSION"

if (( USER_INSTALL )); then BIN_DIR="$HOME/.local/bin"; else BIN_DIR=/usr/local/bin; fi
step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
die()  { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "curl is required. Install it with your package manager and run this again."

case "$(uname -s)" in
  Darwin) OS=darwin ;;
  Linux) OS=linux ;;
  *) die "unsupported OS $(uname -s). The course supports macOS and Linux (on Windows, use WSL)." ;;
esac
case "$(uname -m)" in
  arm64|aarch64) ARCH=arm64 ;;
  x86_64|amd64) ARCH=amd64 ;;
  *) die "unsupported CPU $(uname -m)" ;;
esac

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi
}

# installed_version <cmd> <version args...>: prints e.g. v1.8.1, or nothing
installed_version() {
  local cmd=$1; shift
  command -v "$cmd" >/dev/null 2>&1 || return 0
  local v
  v="$("$cmd" "$@" 2>/dev/null | sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | head -1 || true)"
  [[ -n "$v" ]] && echo "v${v#v}"
  return 0
}

# download_release <asset> <name> [dir]: download a release asset, check its .sha256,
# install as <dir>/<name> (default BIN_DIR). sudo only if <dir> isn't writable.
download_release() {
  local asset=$1 name=$2 dir=${3:-$BIN_DIR} tmp want got sudo=""
  tmp="$(mktemp -d)"
  note "downloading $RELEASES/$asset"
  curl -fsSL -o "$tmp/$asset" "$RELEASES/$asset" || { rm -rf "$tmp"; die "download failed. Is there a $asset for $VERSION? See https://github.com/agentgateway/agentgateway/releases/tag/$VERSION"; }
  curl -fsSL -o "$tmp/$asset.sha256" "$RELEASES/$asset.sha256" || { rm -rf "$tmp"; die "could not download $asset.sha256"; }
  want="$(awk '{print $1; exit}' "$tmp/$asset.sha256")"
  got="$(sha256 "$tmp/$asset")"
  [[ -n "$want" && "$want" == "$got" ]] || { rm -rf "$tmp"; die "checksum mismatch for $asset (expected $want, got $got). Not installing it."; }
  note "checksum OK"
  chmod +x "$tmp/$asset"
  mkdir -p "$dir" 2>/dev/null || true
  if [[ ! -w "$dir" ]]; then sudo=sudo; note "installing to $dir (sudo may ask for your password)"; fi
  $sudo mkdir -p "$dir"
  $sudo install -m 0755 "$tmp/$asset" "$dir/$name"
  rm -rf "$tmp"
  note "installed $dir/$name"
}

# install_dir <cmd>: where to install <cmd>. If a copy is already first on PATH in a
# folder you can write to (such as ~/.local/bin), replace that copy, so the new version
# is the one that runs. Otherwise BIN_DIR.
install_dir() {
  local existing
  existing="$(command -v "$1" 2>/dev/null || true)"
  if [[ -n "$existing" && -w "$(dirname "$existing")" ]]; then dirname "$existing"; else echo "$BIN_DIR"; fi
}

# shadow_hint <cmd> <installed-path>: explain an older copy that is earlier on PATH
shadow_hint() {
  local first
  first="$(command -v "$1" 2>/dev/null || echo none)"
  if [[ "$first" != "$2" && "$first" != none ]]; then
    echo "An older $1 at $first comes first on your PATH, so the new one at $2 doesn't run. Remove the old one: rm \"$first\" && hash -r"
  else
    echo "Check which $1 is first on your PATH: $first"
  fi
}

on_path() {
  case ":$PATH:" in *":$BIN_DIR:"*) ;; *) note "Add $BIN_DIR to your PATH:  export PATH=\"$BIN_DIR:\$PATH\"  (put it in your shell profile)"; export PATH="$BIN_DIR:$PATH" ;; esac
}

# ---- agentgateway ---------------------------------------------------------------
step "agentgateway $VERSION"
(( USER_INSTALL )) && on_path
have="$(installed_version agentgateway --version)"
if [[ "$have" == "$VERSION" ]]; then
  note "already installed: $(command -v agentgateway) ($have)"
else
  [[ -n "$have" ]] && note "found $have at $(command -v agentgateway), installing $VERSION"
  dir="$(install_dir agentgateway)"
  if (( USER_INSTALL )) || [[ "$dir" != "$BIN_DIR" ]]; then
    download_release "agentgateway-$OS-$ARCH" agentgateway "$dir"
  else
    note "running the official installer: curl -sL https://agentgateway.dev/install | bash -s -- --version $VERSION"
    curl -sL https://agentgateway.dev/install | bash -s -- --version "$VERSION"
    dir=/usr/local/bin
  fi
  hash -r
  have="$(installed_version agentgateway --version)"
  [[ "$have" == "$VERSION" ]] || die "agentgateway reports '${have:-nothing}', expected $VERSION. $(shadow_hint agentgateway "$dir/agentgateway")"
  note "agentgateway $have is ready"
fi

# ---- agctl ----------------------------------------------------------------------
step "agctl $VERSION"
have="$(installed_version agctl version)"
if [[ "$have" == "$VERSION" ]]; then
  note "already installed: $(command -v agctl) ($have)"
else
  [[ -n "$have" ]] && note "found $have at $(command -v agctl), installing $VERSION"
  dir="$(install_dir agctl)"
  download_release "agctl-$OS-$ARCH" agctl "$dir"
  hash -r
  have="$(installed_version agctl version)"
  [[ "$have" == "$VERSION" ]] || die "agctl reports '${have:-nothing}', expected $VERSION. $(shadow_hint agctl "$dir/agctl")"
  note "agctl $have is ready"
fi

# ---- .env -----------------------------------------------------------------------
step "Course settings (.env)"
ENV_FILE="$REPO_ROOT/.env"
if [[ -f "$ENV_FILE" ]]; then
  note ".env already exists, keeping your settings"
else
  cp "$REPO_ROOT/.env.example" "$ENV_FILE"
  chmod 600 "$ENV_FILE"
  note "created .env from .env.example"
fi

# env_get <name>: a value from .env (last assignment wins), without sourcing the file
env_get() { sed -n "s/^$1=//p" "$ENV_FILE" | tail -1 | sed -e 's/^["'\'']//' -e 's/["'\'']$//'; }

if [[ "$(env_get SESSION_KEY)" =~ ^[0-9a-fA-F]{64}$ ]]; then
  note "SESSION_KEY is already set"
else
  command -v openssl >/dev/null 2>&1 || die "openssl is required to generate a session key"
  key="$(openssl rand -hex 32)"
  tmp="$(mktemp)"
  if grep -q '^SESSION_KEY=' "$ENV_FILE"; then
    awk -v k="$key" '/^SESSION_KEY=/{print "SESSION_KEY=" k; next} {print}' "$ENV_FILE" >"$tmp"
  else
    cat "$ENV_FILE" >"$tmp"; [[ -n "$(tail -c1 "$ENV_FILE")" ]] && echo >>"$tmp"
    echo "SESSION_KEY=$key" >>"$tmp"
  fi
  cat "$tmp" >"$ENV_FILE"; rm -f "$tmp"; unset key
  note "generated a SESSION_KEY in .env (not shown)"
fi

# ---- Models ---------------------------------------------------------------------
step "Models"
provider="$(env_get COURSE_PROVIDER)"; provider="${provider:-ollama}"
if [[ "$provider" != ollama ]]; then
  note "COURSE_PROVIDER=$provider: no local models needed. Put your API key in .env (lesson 0.2)."
elif (( ! PULL_MODELS )); then
  note "skipped (--no-models)"
elif ! command -v ollama >/dev/null 2>&1; then
  note "Ollama is not installed. Download it from https://ollama.com/download, start it, then run this again."
else
  big="$(env_get COURSE_MODEL)"; big="${big:-$OLLAMA_MODEL}"
  small="$(env_get COURSE_MODEL_SMALL)"; small="${small:-$OLLAMA_MODEL_SMALL}"
  for m in "$big" "$small"; do
    note "ollama pull $m"
    ollama pull "$m" || note "could not pull $m. Is Ollama running? Start the Ollama app (or run: ollama serve) and run this again."
  done
fi

# ---- Doctor ---------------------------------------------------------------------
step "Checking your toolkit (tools/doctor.sh)"
exec "$REPO_ROOT/tools/doctor.sh"
