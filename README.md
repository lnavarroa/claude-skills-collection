# claude-skills-collection

Mi colección personal de **skills para Claude**. Cada skill vive una sola vez en `skills/<nombre>/SKILL.md` y se puede usar en cualquier parte:

| Dónde | Cómo | Alcance |
| --- | --- | --- |
| Claude Code, como plugin | `/plugin marketplace add lnavarroa/claude-skills-collection` | Global o por proyecto, se actualiza solo |
| Claude Code, global | `./scripts/install.sh` → `~/.claude/skills/` | Todos tus proyectos |
| Claude Code, un proyecto | `./scripts/install.sh --project <ruta>` → `<ruta>/.claude/skills/` | Solo ese repo (y quien lo clone) |
| claude.ai / app de escritorio | `./scripts/package.sh` → subir `dist/<skill>.zip` | Tu cuenta |
| API de Claude | Subir el mismo zip a la API de Skills | Tus apps |

## Skills disponibles

| Skill | Categoría | Para qué |
| --- | --- | --- |
| [`crear-skill`](skills/crear-skill/SKILL.md) | core | Crear o revisar skills de esta colección siguiendo sus convenciones |

## 1. Como plugin de Claude Code (recomendado)

El repo es un *marketplace* de plugins. Cada categoría es un plugin, y `all` las trae todas:

```bash
claude plugin marketplace add lnavarroa/claude-skills-collection
claude plugin install all@lnavarroa-skills        # todo
claude plugin install core@lnavarroa-skills       # solo una categoría
```

Dentro de una sesión: `/plugin marketplace add lnavarroa/claude-skills-collection` y luego `/plugin`.
Las skills de un plugin se invocan con prefijo, p. ej. `/core:crear-skill`; Claude también las activa solo según su `description`.

Actualizar: `claude plugin marketplace update lnavarroa-skills`.

Para que un proyecto lo active a todo el equipo, agrega en su `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "lnavarroa-skills": { "source": { "source": "github", "repo": "lnavarroa/claude-skills-collection" } }
  },
  "enabledPlugins": { "all@lnavarroa-skills": true }
}
```

## 2. Con symlinks (global o por proyecto)

```bash
git clone https://github.com/lnavarroa/claude-skills-collection ~/claude-skills-collection
cd ~/claude-skills-collection

./scripts/install.sh --list                     # ver qué hay
./scripts/install.sh                            # todas, en ~/.claude/skills
./scripts/install.sh crear-skill                # solo algunas
./scripts/install.sh --project ~/code/mi-app    # en un proyecto
./scripts/install.sh --project . --copy x       # copia real, para commitearla en ese proyecto
./scripts/install.sh --uninstall crear-skill    # quitar
```

Con symlinks, `git pull` en este repo actualiza las skills en todos lados. Sin prefijo: se invocan como `/crear-skill`.

## 3. En claude.ai, la app de escritorio o la API

```bash
./scripts/package.sh            # genera dist/<skill>.zip
```

Sube el zip en claude.ai → Configuración → Capacidades → Skills. El CI también genera los zips como artefacto en cada push.

## Crear una skill nueva

1. Copia `templates/SKILL.template.md` a `skills/<nombre>/SKILL.md` (o pídele a Claude que use la skill `crear-skill`).
2. Completa `name`, `description`, `metadata.category` y las instrucciones.
3. Valida y regenera el marketplace:
   ```bash
   python3 scripts/validate.py
   python3 scripts/build_marketplace.py
   ```
4. Commit y push.

Las categorías (= plugins) se definen en `collection.json`. `.claude-plugin/marketplace.json` se genera; no lo edites a mano.

## Estructura

```
.claude-plugin/marketplace.json   # generado: categorías → plugins
collection.json                   # nombre del marketplace y categorías
skills/<nombre>/SKILL.md          # una carpeta por skill (+ references/, scripts/, assets/)
templates/SKILL.template.md
scripts/  validate.py · build_marketplace.py · install.sh · package.sh
.github/workflows/ci.yml          # valida, comprueba el marketplace y empaqueta
```
