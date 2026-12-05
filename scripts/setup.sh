#!/usr/bin/env bash
# Instala o actualiza en este equipo los plugins y skills de Claude Code listados en plugins.yaml.
#
#   bash scripts/setup.sh                 # desde el repo clonado
#   curl -fsSL https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.sh | bash
#
# Opciones:
#   --file RUTA|URL   usar otro plugins.yaml
#   --no-update       solo agregar e instalar lo que falte, sin actualizar lo existente
#
# Se puede correr las veces que quieras: lo que ya está instalado se actualiza.
set -uo pipefail

DEFAULT_URL="https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/plugins.yaml"
export CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS="${CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS:-600000}"   # repos grandes
SOURCE=""
UPDATE=1

while [[ $# -gt 0 ]]; do
  case "$1" in
    --file) SOURCE="${2:?falta la ruta tras --file}"; shift 2 ;;
    --no-update) UPDATE=0; shift ;;
    -h|--help) sed -n '2,11p' "$0" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

command -v claude >/dev/null || { echo "✗ No encuentro 'claude'. Instala Claude Code: curl -fsSL https://claude.ai/install.sh | bash"; exit 1; }
command -v git >/dev/null || { echo "✗ Falta git (sudo apt install git)"; exit 1; }

# 1. Leer plugins.yaml: el del repo si el script corre desde ahí; si no, el de GitHub.
if [[ -z "$SOURCE" ]]; then
  here="$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd)"
  if [[ -n "${BASH_SOURCE[0]:-}" && -f "$here/../plugins.yaml" ]]; then SOURCE="$here/../plugins.yaml"; else SOURCE="$DEFAULT_URL"; fi
fi
if [[ "$SOURCE" =~ ^https?:// ]]; then
  YAML="$(curl -fsSL "$SOURCE")" || { echo "✗ No pude descargar $SOURCE"; exit 1; }
else
  YAML="$(cat "$SOURCE")" || exit 1
fi
echo "Usando $SOURCE"

# 2. Parsear el YAML (formato simple, ver plugins.yaml). Salida, una línea por entrada:
#      M dueño/repo plugin1 plugin2 ...    (sección marketplaces)
#      S dueño/repo nombre-carpeta          (sección skills)
PARSED="$(printf '%s\n' "$YAML" | awk '
  function trim(s) { gsub(/^[ \t"\047]+|[ \t"\047]+$/, "", s); return s }
  function norm(r) { sub(/^https?:\/\/github\.com\//, "", r); sub(/\.git$/, "", r); sub(/\/$/, "", r); return r }
  function flush() {
    if (repo != "") {
      if (sect == "skills") { if (name == "") { name = repo; sub(/.*\//, "", name) }; print "S " repo " " name }
      else print "M " repo plist
    }
    repo = ""; plist = ""; name = ""
  }
  { sub(/\r$/, ""); sub(/[ \t]+#.*$/, "") }
  /^[ \t]*(#|$)/ { next }
  /^[^ \t-][^:]*:/ { flush(); sect = $0; sub(/:.*/, "", sect); inlist = 0; next }
  /^[ \t]*(-[ \t]+)?repo:/ { flush(); l = $0; sub(/^[ \t]*(-[ \t]+)?repo:/, "", l); repo = norm(trim(l)); inlist = 0; next }
  /^[ \t]*name:/ { l = $0; sub(/^[ \t]*name:/, "", l); name = trim(l); next }
  /^[ \t]*plugins:/ {
    l = $0; sub(/^[ \t]*plugins:/, "", l); l = trim(l)
    if (l ~ /^\[/) { gsub(/[\[\]]/, "", l); n = split(l, a, ","); for (i = 1; i <= n; i++) { p = trim(a[i]); if (p != "") plist = plist " " p }; inlist = 0 }
    else inlist = 1
    next
  }
  inlist && /^[ \t]*-[ \t]*[^ \t]/ { l = $0; sub(/^[ \t]*-[ \t]*/, "", l); plist = plist " " trim(l); next }
  { inlist = 0 }
  END { flush() }
')"
ENTRIES="$(printf '%s\n' "$PARSED" | sed -n 's/^M //p')"
SKILLS="$(printf '%s\n' "$PARSED" | sed -n 's/^S //p')"
[[ -n "$ENTRIES$SKILLS" ]] || { echo "✗ No encontré marketplaces ni skills en $SOURCE"; exit 1; }

# Todas las llamadas a claude llevan </dev/null: con `curl | bash` el stdin es el propio script.

# Nombre del marketplace registrado para un repo (sale de `claude plugin marketplace list --json`).
marketplace_name() {
  claude plugin marketplace list --json </dev/null 2>/dev/null | REPO="$1" python3 -c '
import json, os, sys
repo = os.environ["REPO"].lower()
for m in json.load(sys.stdin):
    src = (m.get("repo") or m.get("url") or "").lower().removesuffix(".git")
    if src == repo or src.endswith("/" + repo):
        print(m["name"]); break
' 2>/dev/null
}
command -v python3 >/dev/null || { echo "✗ Falta python3 (sudo apt install python3)"; exit 1; }

FAILS=0
# 3. Agregar marketplaces (si ya existen, no pasa nada).
while read -r repo _; do
  [[ -n "$repo" ]] || continue
  echo "→ Marketplace $repo"
  if ! claude plugin marketplace add "$repo" </dev/null >/tmp/claude-setup.$$ 2>&1; then
    echo "  ✗ no se pudo agregar:"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -5; FAILS=$((FAILS+1))
  fi
done <<< "$ENTRIES"

if [[ $UPDATE -eq 1 ]]; then
  echo "→ Actualizando catálogos"
  claude plugin marketplace update </dev/null >/dev/null 2>&1 || echo "  ! alguna actualización falló; sigo con lo que hay"
fi

# 4. Instalar (o actualizar) cada plugin.
while read -r repo plugins; do
  [[ -n "$repo" ]] || continue
  name="$(marketplace_name "$repo")"
  if [[ -z "$name" ]]; then echo "  ✗ $repo no quedó registrado; salto sus plugins"; FAILS=$((FAILS+1)); continue; fi
  for p in $plugins; do
    id="$p@$name"
    if claude plugin install "$id" </dev/null >/tmp/claude-setup.$$ 2>&1; then
      if grep -q "already installed" /tmp/claude-setup.$$; then
        if [[ $UPDATE -eq 1 ]] && claude plugin update "$id" </dev/null >/dev/null 2>&1; then echo "  ✓ $id (al día)"; else echo "  = $id (ya instalado)"; fi
      else
        echo "  + $id"
      fi
    else
      echo "  ✗ $id:"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -3; FAILS=$((FAILS+1))
    fi
  done
done <<< "$ENTRIES"

# 5. Skills que se instalan con git clone en ~/.claude/skills/<nombre>.
SKILLS_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
while read -r repo name; do
  [[ -n "$repo" ]] || continue
  dest="$SKILLS_DIR/$name"
  echo "→ Skill $repo → $dest"
  if [[ -d "$dest/.git" ]]; then
    if [[ $UPDATE -eq 0 ]]; then echo "  = $name (ya instalada)"
    elif git -C "$dest" pull --ff-only -q </dev/null >/tmp/claude-setup.$$ 2>&1; then echo "  ✓ $name (al día)"
    else echo "  ✗ $name: git pull falló (¿cambios locales?):"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -3; FAILS=$((FAILS+1)); fi
  elif [[ -e "$dest" ]]; then
    echo "  ! $dest ya existe y no es un clon de git; lo dejo como está"
  else
    mkdir -p "$SKILLS_DIR"
    if git clone -q --depth 1 "https://github.com/$repo.git" "$dest" </dev/null >/tmp/claude-setup.$$ 2>&1; then echo "  + $name"
    else echo "  ✗ $name: no se pudo clonar:"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -3; FAILS=$((FAILS+1)); fi
  fi
done <<< "$SKILLS"
rm -f /tmp/claude-setup.$$

echo
if [[ $FAILS -eq 0 ]]; then echo "Listo. Abre una sesión nueva de Claude Code para usar los plugins y skills."; else echo "Terminó con $FAILS error(es)."; fi
exit $(( FAILS > 0 ))
