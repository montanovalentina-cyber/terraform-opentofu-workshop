#!/usr/bin/env bash
set -euo pipefail
for cmd in curl unzip sha256sum install mktemp; do
  command -v "$cmd" >/dev/null || { echo "Falta $cmd. Consulta la guía." >&2; exit 1; }
done
case "$(uname -sm)" in
  'Linux x86_64')
    arch=amd64
    tf=c020da3e2b9e6ab1484119034bfe4233aa2b1669fc10e2455edded020ccd0510
    ot=3bbd03884e96daa05e11c94ae3d785ba4506d945993c636868eb9b847e3298ba ;;
  'Linux aarch64')
    arch=arm64
    tf=f776c79bfd8ab9c2ddef36a2a2c27b8b44f9cd0ab56f7e6ce1e39e5884a985db
    ot=9ac9aba534832edfa9d667a818841374ec04c3355dd22d746fc3ca66a50f4c6a ;;
  *) echo "Usa Linux x86_64 o aarch64" >&2; exit 1 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
dest="$HOME/.local/taller-iac/bin"
mkdir -p "$dest"
fetch_cli() {
  local file="${1}_${2}_linux_${arch}.zip"
  curl --retry 3 -fsSLO "$3/$file"
  printf '%s  %s\n' "$4" "$file" | sha256sum -c -
  unzip -q "$file" "$1"
  install -m 755 "$1" "$dest/$1"
  "$dest/$1" version
}
fetch_cli terraform 1.17.3 https://releases.hashicorp.com/terraform/1.17.3 "$tf"
fetch_cli tofu 1.13.11 https://github.com/opentofu/opentofu/releases/download/v1.13.11 "$ot"
