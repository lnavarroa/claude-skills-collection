#!/usr/bin/env bash
# Instala o actualiza en este equipo los plugins y skills de Claude Code listados en plugins.yaml.
#
#   bash scripts/setup.sh                 # desde el repo clonado
#   curl -fsSL https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.sh | bash
#
# Opciones:
#   --file RUTA|URL   usar otro plugins.yaml
#   --no-update       solo agregar e instalar lo que falte, sin actualizar lo existente
#   --solo NOMBRE     instalar o actualizar SOLO lo que coincida con NOMBRE (parte del repo o del nombre),
#                     p. ej. --solo marketingskills, --solo career-ops. Si es una skill de la colección
#                     (external/ o skills/), actualiza solo el marketplace propio. Mucho más rápido.
#
# Se puede correr las veces que quieras: lo que ya está instalado se actualiza.
set -uo pipefail

DEFAULT_URL="https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/plugins.yaml"
export CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS="${CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS:-600000}"   # repos grandes
SOURCE=""
UPDATE=1
SOLO=""
OWN_REPO="lnavarroa/claude-skills-collection"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --file) SOURCE="${2:?falta la ruta tras --file}"; shift 2 ;;
    --no-update) UPDATE=0; shift ;;
    --solo) SOLO="${2:?falta el nombre tras --solo}"; shift 2 ;;
    -h|--help) sed -n '2,14p' "$0" 2>/dev/null | sed 's/^# \{0,1\}//'; exit 0 ;;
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

# 2. Parsear el YAML (formato simple, ver plugins.yaml). Salida, una línea por entrada,
#    con campos separados por \x1f (no por tab: bash junta tabs seguidos y perdería campos vacíos):
#      M  dueño/repo  "plugin1 plugin2"  "sparse1 sparse2"     (sección marketplaces)
#      S  dueño/repo  nombre  ruta  post_install                (sección skills)
#      P  dueño/repo  nombre  ruta  post_install                (sección projects)
#      T  dueño/repo  nombre  comando  install  install_windows (sección tools: solo se revisa)
SEP=$'\x1f'
PARSED="$(printf '%s\n' "$YAML" | awk -v SEP="$SEP" '
  function trim(s) { gsub(/^[ \t"\047]+|[ \t"\047]+$/, "", s); return s }
  function norm(r) { sub(/^https?:\/\/github\.com\//, "", r); sub(/\.git$/, "", r); sub(/\/$/, "", r); return r }
  function listval(l,   out, n, a, i, p) {
    out = ""
    if (l ~ /^\[/) { gsub(/[\[\]]/, "", l); n = split(l, a, ","); for (i = 1; i <= n; i++) { p = trim(a[i]); if (p != "") out = out (out == "" ? "" : " ") p } }
    else if (l != "") out = trim(l)
    return out
  }
  function flush(   t) {
    if (repo != "") {
      if (name == "") { name = repo; sub(/.*\//, "", name) }
      if (sect == "tools") { if (cmd == "") cmd = name; print "T" SEP repo SEP name SEP cmd SEP inst SEP instw }
      else if (sect == "skills" || sect == "projects") { t = (sect == "skills") ? "S" : "P"; print t SEP repo SEP name SEP path SEP post }
      else print "M" SEP repo SEP plist SEP sparse
    }
    repo = ""; plist = ""; name = ""; path = ""; post = ""; sparse = ""; cmd = ""; inst = ""; instw = ""
  }
  { sub(/\r$/, ""); sub(/[ \t]+#.*$/, "") }
  /^[ \t]*(#|$)/ { next }
  /^[^ \t-][^:]*:/ { flush(); sect = $0; sub(/:.*/, "", sect); inlist = ""; next }
  /^[ \t]*(-[ \t]+)?repo:/ { flush(); l = $0; sub(/^[ \t]*(-[ \t]+)?repo:/, "", l); repo = norm(trim(l)); inlist = ""; next }
  /^[ \t]*name:/ { l = $0; sub(/^[ \t]*name:/, "", l); name = trim(l); inlist = ""; next }
  /^[ \t]*path:/ { l = $0; sub(/^[ \t]*path:/, "", l); path = trim(l); inlist = ""; next }
  /^[ \t]*post_install:/ { l = $0; sub(/^[ \t]*post_install:/, "", l); post = trim(l); inlist = ""; next }
  /^[ \t]*command:/ { l = $0; sub(/^[ \t]*command:/, "", l); cmd = trim(l); inlist = ""; next }
  /^[ \t]*install:/ { l = $0; sub(/^[ \t]*install:/, "", l); inst = trim(l); inlist = ""; next }
  /^[ \t]*install_windows:/ { l = $0; sub(/^[ \t]*install_windows:/, "", l); instw = trim(l); inlist = ""; next }
  /^[ \t]*(plugins|sparse):/ {
    k = $0; sub(/^[ \t]*/, "", k); sub(/:.*/, "", k)
    l = $0; sub(/^[ \t]*(plugins|sparse):/, "", l); l = trim(l)
    v = listval(l); if (k == "plugins") plist = v; else sparse = v
    inlist = (l == "") ? k : ""
    next
  }
  inlist != "" && /^[ \t]*-[ \t]*[^ \t]/ {
    l = $0; sub(/^[ \t]*-[ \t]*/, "", l); l = trim(l)
    if (inlist == "plugins") plist = plist (plist == "" ? "" : " ") l; else sparse = sparse (sparse == "" ? "" : " ") l
    next
  }
  { inlist = "" }
  END { flush() }
')"
# --solo: quedarse solo con las entradas que coinciden. Si no hay, buscar la skill en la colección propia.
if [[ -n "$SOLO" ]]; then
  pat="$(printf '%s' "$SOLO" | tr '[:upper:]' '[:lower:]')"
  pat="${pat#https://github.com/}"; pat="${pat%.git}"; pat="${pat%/}"
  FILTERED="$(printf '%s\n' "$PARSED" | awk -F"$SEP" -v p="$pat" 'index(tolower($2), p) || index(tolower($3), p)')"
  # ¿es también una skill de la colección propia (external/ o skills/)? → actualizar el marketplace propio
  root="$(cd "$(dirname "$SOURCE")" 2>/dev/null && pwd)"
  if [[ -n "$root" && ( -d "$root/external/$SOLO" || -d "$root/skills/$SOLO" ) ]] || \
     { [[ -n "$root" && -f "$root/external-skills.yaml" ]] && grep -v '^[[:space:]]*#' "$root/external-skills.yaml" | grep -qi -- "$pat"; }; then
    echo "→ $SOLO es una skill de tu colección: actualizo el marketplace propio"
    OWN="$(printf '%s\n' "$PARSED" | awk -F"$SEP" -v p="$OWN_REPO" 'tolower($2) == p')"
    FILTERED="$(printf '%s\n%s\n' "$FILTERED" "$OWN" | awk 'NF && !seen[$0]++')"
  fi
  [[ -n "$FILTERED" ]] || { echo "✗ No encontré '$SOLO' en plugins.yaml ni en la colección"; exit 1; }
  PARSED="$FILTERED"
fi
ENTRIES="$(printf '%s\n' "$PARSED" | grep '^M' || true)"
CLONES="$(printf '%s\n' "$PARSED" | grep '^[SP]' || true)"
TOOLS="$(printf '%s\n' "$PARSED" | grep '^T' || true)"
[[ -n "$ENTRIES$CLONES$TOOLS" ]] || { echo "✗ No encontré nada que instalar en $SOURCE"; exit 1; }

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
while IFS="$SEP" read -r _ repo _ sparse; do
  [[ -n "$repo" ]] || continue
  echo "→ Marketplace $repo${sparse:+ (solo: $sparse)}"
  # shellcheck disable=SC2086  # sparse son varias rutas separadas por espacio
  if ! claude plugin marketplace add "$repo" ${sparse:+--sparse $sparse} </dev/null >/tmp/claude-setup.$$ 2>&1; then
    echo "  ✗ no se pudo agregar:"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -5; FAILS=$((FAILS+1))
  fi
done <<< "$ENTRIES"

if [[ $UPDATE -eq 1 ]]; then
  if [[ -n "$SOLO" ]]; then
    # solo los catálogos de lo elegido (rápido); sin nombre se actualizarían todos
    while IFS="$SEP" read -r _ repo _ _; do
      [[ -n "$repo" ]] || continue
      n="$(marketplace_name "$repo")"
      [[ -n "$n" ]] && { echo "→ Actualizando catálogo $n"; claude plugin marketplace update "$n" </dev/null >/dev/null 2>&1 || echo "  ! no se pudo actualizar $n"; }
    done <<< "$ENTRIES"
  else
    echo "→ Actualizando catálogos"
    claude plugin marketplace update </dev/null >/dev/null 2>&1 || echo "  ! alguna actualización falló; sigo con lo que hay"
  fi
fi

# 4. Instalar (o actualizar) cada plugin.
while IFS="$SEP" read -r _ repo plugins _; do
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

# 5. Repos que se instalan con git clone:
#    skills   → ~/.claude/skills/<nombre>       (Claude Code los carga como skills personales)
#    projects → ~/claude-projects/<nombre>      (proyectos completos: abres Claude Code dentro de ellos)
SKILLS_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
PROJECTS_DIR="${CLAUDE_PROJECTS_DIR:-$HOME/claude-projects}"
PENDING=()
while IFS="$SEP" read -r kind repo name path post; do
  [[ -n "$repo" ]] || continue
  if [[ -n "$path" ]]; then dest="${path/#\~/$HOME}"
  elif [[ "$kind" == "S" ]]; then dest="$SKILLS_DIR/$name"
  else dest="$PROJECTS_DIR/$name"; fi
  label="Skill"; [[ "$kind" == "P" ]] && label="Proyecto"
  echo "→ $label $repo → $dest"
  if [[ -d "$dest/.git" ]]; then
    if [[ $UPDATE -eq 0 ]]; then echo "  = $name (ya instalado)"
    elif git -C "$dest" pull --ff-only -q </dev/null >/tmp/claude-setup.$$ 2>&1; then echo "  ✓ $name (al día)"
    else echo "  ✗ $name: git pull falló (¿cambios locales?):"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -3; FAILS=$((FAILS+1)); fi
  elif [[ -e "$dest" ]]; then
    echo "  ! $dest ya existe y no es un clon de git; lo dejo como está"
  else
    mkdir -p "$(dirname "$dest")"
    if git clone -q --depth 1 "https://github.com/$repo.git" "$dest" </dev/null >/tmp/claude-setup.$$ 2>&1; then
      echo "  + $name"
      [[ -n "$post" ]] && PENDING+=("$name: cd \"$dest\" && $post")
    else echo "  ✗ $name: no se pudo clonar:"; sed 's/^/    /' /tmp/claude-setup.$$ | tail -3; FAILS=$((FAILS+1)); fi
  fi
done <<< "$CLONES"
rm -f /tmp/claude-setup.$$

# 6. Herramientas de sistema (sección tools): solo se revisa si están; no se instalan solas.
MISSING=()
while IFS="$SEP" read -r _ repo name cmd inst _; do
  [[ -n "$repo" ]] || continue
  if command -v "$cmd" >/dev/null 2>&1; then echo "→ Herramienta $name: ✓ instalada"
  else echo "→ Herramienta $name: ✗ falta"; MISSING+=("$name: ${inst:-ver https://github.com/$repo}"); fi
done <<< "$TOOLS"

if [[ ${#MISSING[@]} -gt 0 ]]; then
  echo
  echo "Herramientas que faltan en este equipo (instálalas tú):"
  for m in "${MISSING[@]}"; do echo "  • $m"; done
fi

if [[ ${#PENDING[@]} -gt 0 ]]; then
  echo
  echo "Pendiente (instalación de dependencias, una vez por equipo; revísalo antes de ejecutarlo):"
  for p in "${PENDING[@]}"; do echo "  • $p"; done
fi

echo
if [[ $FAILS -eq 0 ]]; then echo "Listo. Abre una sesión nueva de Claude Code para usar los plugins y skills."; else echo "Terminó con $FAILS error(es)."; fi
exit $(( FAILS > 0 ))
