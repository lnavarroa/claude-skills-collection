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

if [[ $# -eq 0 ]]; then
  for d in skills external; do
    for f in "$REPO_DIR/$d"/*/SKILL.md; do [[ -f "$f" ]] && set -- "$@" "$(basename "$(dirname "$f")")"; done
  done
fi

for name in "$@"; do
  base=""
  for d in skills external; do [[ -f "$REPO_DIR/$d/$name/SKILL.md" ]] && { base="$REPO_DIR/$d"; break; }; done
  [[ -n "$base" ]] || { echo "✗ $name no existe" >&2; continue; }
  rm -f "$DIST/$name.zip"
  # La carpeta va en la raíz del zip, con SKILL.md dentro, como espera claude.ai.
  (cd "$base" && zip -qr "$DIST/$name.zip" "$name" -x '*/.DS_Store' '*/__pycache__/*' '*.pyc')
  echo "✓ dist/$name.zip"
done
