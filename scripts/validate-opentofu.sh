#!/usr/bin/env bash
set -euo pipefail
command -v tofu >/dev/null || { echo "Instala tofu y revisa PATH" >&2; exit 1; }
cd "$(dirname "$0")/../opentofu"
for dir in lab local; do
  (
    cd "$dir"
    tofu fmt -check -recursive
    tofu init -backend=false -input=false -lockfile=readonly
    tofu validate
  )
done
