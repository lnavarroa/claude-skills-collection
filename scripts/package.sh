#!/usr/bin/env bash
# Empaqueta cada skill como dist/<nombre>.zip para subirla a claude.ai
# (Configuración → Capacidades → Skills) o a la API de Skills.
#
#   ./scripts/package.sh              # todas
#   ./scripts/package.sh crear-skill  # solo esa
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$REPO_DIR/dist"
mkdir -p "$DIST"
cd "$REPO_DIR/skills"

if [[ $# -eq 0 ]]; then
  set --
  for f in */SKILL.md; do [[ -f "$f" ]] && set -- "$@" "${f%/SKILL.md}"; done
fi

for name in "$@"; do
  [[ -f "$name/SKILL.md" ]] || { echo "✗ $name no existe" >&2; continue; }
  rm -f "$DIST/$name.zip"
  # La carpeta va en la raíz del zip, con SKILL.md dentro, como espera claude.ai.
  zip -qr "$DIST/$name.zip" "$name" -x '*/.DS_Store' '*/__pycache__/*' '*.pyc'
  echo "✓ dist/$name.zip"
done
