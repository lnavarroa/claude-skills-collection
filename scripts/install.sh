#!/usr/bin/env bash
# Instala skills de esta colección en Claude Code, a nivel global o de proyecto.
#
#   ./scripts/install.sh                      # todas, global (~/.claude/skills), con symlinks
#   ./scripts/install.sh crear-skill otra     # solo esas
#   ./scripts/install.sh --project ~/mi-app   # en ~/mi-app/.claude/skills
#   ./scripts/install.sh --copy ...           # copia en vez de symlink (p. ej. para commitear en un proyecto)
#   ./scripts/install.sh --uninstall ...      # quita las skills instaladas desde esta colección
#   ./scripts/install.sh --list               # lista las skills disponibles
#
# Con symlinks, un `git pull` en este repo actualiza las skills en todos lados.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC_DIRS=("$REPO_DIR/skills" "$REPO_DIR/external")   # propias y de terceros
TARGET="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
MODE="link"
ACTION="install"
FORCE=0
NAMES=()

realpath_() { (cd "$1" 2>/dev/null && pwd -P); }
usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -g|--global)  TARGET="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"; shift ;;
    -p|--project) [[ $# -ge 2 ]] || { echo "Falta la ruta tras --project" >&2; exit 2; }
                  TARGET="$(cd "$2" && pwd)/.claude/skills"; shift 2 ;;
    -c|--copy)    MODE="copy"; shift ;;
    -l|--link)    MODE="link"; shift ;;
    -f|--force)   FORCE=1; shift ;;
    -u|--uninstall) ACTION="uninstall"; shift ;;
    --list)       ACTION="list"; shift ;;
    -h|--help)    usage 0 ;;
    -*)           echo "Opción desconocida: $1" >&2; usage 2 ;;
    *)            NAMES+=("$1"); shift ;;
  esac
done

available() { for d in "${SRC_DIRS[@]}"; do for f in "$d"/*/SKILL.md; do [[ -f "$f" ]] && basename "$(dirname "$f")"; done; done; }
src_of() { for d in "${SRC_DIRS[@]}"; do [[ -f "$d/$1/SKILL.md" ]] && { echo "$d/$1"; return; }; done; echo "$REPO_DIR/skills/$1"; }

if [[ "$ACTION" == "list" ]]; then
  for n in $(available); do
    desc="$(awk '/^description:/{sub(/^description: */,""); print; exit}' "$(src_of "$n")/SKILL.md")"
    printf '  %-28s %s\n' "$n" "${desc:0:90}"
  done
  exit 0
fi

if [[ ${#NAMES[@]} -eq 0 ]]; then
  while IFS= read -r n; do NAMES+=("$n"); done < <(available)
fi

mkdir -p "$TARGET"
echo "Destino: $TARGET"

for name in "${NAMES[@]}"; do
  src="$(src_of "$name")"
  dest="$TARGET/$name"
  if [[ ! -f "$src/SKILL.md" ]]; then
    echo "  ✗ $name: no existe en la colección" >&2; continue
  fi

  if [[ "$ACTION" == "uninstall" ]]; then
    if [[ -L "$dest" && "$(realpath_ "$dest")" == "$(realpath_ "$src")" ]]; then
      rm "$dest"; echo "  − $name (symlink eliminado)"
    elif [[ -d "$dest" && $FORCE -eq 1 ]]; then
      rm -rf "$dest"; echo "  − $name (copia eliminada)"
    elif [[ -e "$dest" ]]; then
      echo "  ! $name es una copia o no apunta a este repo; usa --force para borrarla"
    fi
    continue
  fi

  if [[ -e "$dest" || -L "$dest" ]]; then
    if [[ -L "$dest" && "$(realpath_ "$dest")" == "$(realpath_ "$src")" && "$MODE" == "link" ]]; then
      echo "  = $name (ya enlazada)"; continue
    fi
    if [[ $FORCE -ne 1 ]]; then
      echo "  ! $name ya existe en el destino; usa --force para reemplazarla"; continue
    fi
    rm -rf "$dest"
  fi

  if [[ "$MODE" == "link" ]]; then
    ln -s "$src" "$dest"; echo "  + $name (symlink)"
  else
    cp -R "$src" "$dest"; echo "  + $name (copia)"
  fi
done

echo "Listo. Abre una sesión nueva de Claude Code (o usa /reload) para cargarlas."
