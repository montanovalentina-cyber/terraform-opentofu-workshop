#!/usr/bin/env bash
set -euo pipefail
command -v terraform >/dev/null || { echo "Instala terraform y revisa PATH" >&2; exit 1; }
cd "$(dirname "$0")/../terraform"
for dir in lab local; do
  (
    cd "$dir"
    terraform fmt -check -recursive
    terraform init -backend=false -input=false -lockfile=readonly
    terraform validate
  )
done
