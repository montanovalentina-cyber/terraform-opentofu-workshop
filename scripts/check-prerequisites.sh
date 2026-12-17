#!/usr/bin/env bash
set -euo pipefail
for cmd in git curl terraform tofu; do
  command -v "$cmd" >/dev/null || { echo "Falta $cmd. Revisa instalación y PATH" >&2; exit 1; }
done
uname -sm
git --version
curl --version | head -n 1
terraform version
tofu version
if command -v docker >/dev/null && docker version && docker info --format '{{.ServerVersion}}'; then
  echo "Motor accesible. Comprueba los puertos antes de usar lab."
else
  echo "Sin motor accesible. Usa local."
fi
