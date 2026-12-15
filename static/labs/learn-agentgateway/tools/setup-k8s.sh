#!/usr/bin/env bash
# Install the pinned Kubernetes CLIs for module 14. Safe to run again.
#
#   tools/setup-k8s.sh
#
# Installs kubectl, helm and kind from versions.env into /usr/local/bin
# (sudo when that directory is not writable). Docker is separate: module 14
# needs a running Docker daemon before kind can create a cluster.
set -euo pipefail

REPO_ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
# shellcheck disable=SC1091
. "$REPO_ROOT/versions.env"

case "$(uname -s)" in
  Darwin) OS=darwin ;;
  Linux) OS=linux ;;
  *) echo "unsupported OS $(uname -s). Use macOS, Linux, or WSL2." >&2; exit 1 ;;
esac
case "$(uname -m)" in
  arm64|aarch64) ARCH=arm64 ;;
  x86_64|amd64) ARCH=amd64 ;;
  *) echo "unsupported CPU $(uname -m)" >&2; exit 1 ;;
esac

install_file() {
  local src=$1 dest=$2
  chmod +x "$src"
  if [[ -w "$(dirname "$dest")" ]]; then
    install -m 0755 "$src" "$dest"
  else
    sudo install -m 0755 "$src" "$dest"
  fi
}

sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi
}

check_sha() {
  local file=$1 sumfile=$2 want got
  want="$(awk '{print $1; exit}' "$sumfile")"
  got="$(sha256_file "$file")"
  [[ -n "$want" && "$want" == "$got" ]] || { echo "checksum mismatch for $(basename "$file")" >&2; exit 1; }
}

have_version() {
  local cmd=$1 want=$2
  command -v "$cmd" >/dev/null 2>&1 || return 1
  "$cmd" version --client 2>/dev/null | grep -q "$want" && return 0
  "$cmd" version 2>/dev/null | grep -q "$want"
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

if have_version kubectl "$KUBECTL_VERSION"; then
  echo "kubectl $KUBECTL_VERSION already installed"
else
  echo "installing kubectl $KUBECTL_VERSION"
  curl -fsSL -o "$tmp/kubectl" "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/${OS}/${ARCH}/kubectl"
  curl -fsSL -o "$tmp/kubectl.sha256" "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/${OS}/${ARCH}/kubectl.sha256"
  check_sha "$tmp/kubectl" "$tmp/kubectl.sha256"
  install_file "$tmp/kubectl" /usr/local/bin/kubectl
fi

if have_version helm "$HELM_VERSION"; then
  echo "helm $HELM_VERSION already installed"
else
  echo "installing helm $HELM_VERSION"
  asset="helm-${HELM_VERSION}-${OS}-${ARCH}.tar.gz"
  curl -fsSL -o "$tmp/$asset" "https://get.helm.sh/${asset}"
  curl -fsSL -o "$tmp/$asset.sha256" "https://get.helm.sh/${asset}.sha256sum"
  check_sha "$tmp/$asset" "$tmp/$asset.sha256"
  tar -xzf "$tmp/$asset" -C "$tmp"
  install_file "$tmp/${OS}-${ARCH}/helm" /usr/local/bin/helm
fi

if have_version kind "$KIND_VERSION"; then
  echo "kind $KIND_VERSION already installed"
else
  echo "installing kind $KIND_VERSION"
  curl -fsSL -o "$tmp/kind" "https://github.com/kubernetes-sigs/kind/releases/download/${KIND_VERSION}/kind-${OS}-${ARCH}"
  curl -fsSL -o "$tmp/kind.sha256" "https://github.com/kubernetes-sigs/kind/releases/download/${KIND_VERSION}/kind-${OS}-${ARCH}.sha256sum"
  check_sha "$tmp/kind" "$tmp/kind.sha256"
  install_file "$tmp/kind" /usr/local/bin/kind
fi

echo
kubectl version --client
helm version --short
kind version
