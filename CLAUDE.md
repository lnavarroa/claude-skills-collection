# claude-skills-collection

Colección personal de skills (formato Agent Skills) de Luis. El mismo `skills/<nombre>/SKILL.md` se usa en Claude Code, claude.ai y la API.

## Estructura

- `skills/<nombre>/SKILL.md` — una carpeta por skill; `references/`, `scripts/` y `assets/` opcionales dentro.
- `templates/SKILL.template.md` — punto de partida para skills nuevas.
- `collection.json` — nombre del marketplace y descripción de cada categoría.
- `CATALOGO.md` — todo lo de la colección clasificado por tema (#Video, #Juegos...) y por tipo (plugin, skill externa, proyecto, herramienta).
- `.claude-plugin/marketplace.json` — **generado**; no editarlo a mano.
- `external-skills.yaml` — links de GitHub a skills de terceros; `scripts/sync_external.py` las copia a `external/<nombre>/` y fija el commit en `external-skills.lock.json`.
- `external/` — **generado** por `sync_external.py`; no editar a mano (los cambios se pierden al sincronizar). Para modificar una skill externa, cópiala a `skills/` con otro nombre.
- `plugins.yaml` — lo que `scripts/setup.sh` y `scripts/setup.ps1` instalan en cada equipo: `marketplaces:` (plugins), `skills:` (clonadas en `~/.claude/skills/`), `projects:` (clonados en `~/claude-projects/`) y `tools:` (programas de sistema que solo se revisan). Cada entrada lleva un comentario que explica qué hace; mantenlo al agregar una.
- `scripts/` — `setup.sh`, `setup.ps1`, `validate.py`, `build_marketplace.py`, `sync_external.py`, `install.sh`, `package.sh`.

## Convenciones

- Nombre de skill: kebab-case, ≤ 64 caracteres, igual al nombre de la carpeta, sin `claude` ni `anthropic`.
- `description`: qué hace y cuándo usarla, ≤ 1024 caracteres, sin `<` ni `>`.
- Toda skill declara `metadata.category` (una clave de `collection.json`) y `metadata.version`.
- Documentación y skills en español salvo que la skill lo requiera.
- Para crear una skill, sigue `skills/crear-skill/SKILL.md`.
- Al agregar algo de terceros (`plugins.yaml` o `external-skills.yaml`), el comentario explica en español qué hace, uso, requisitos y advertencias, y además dos líneas aparte:
  - `Vender como servicio (TokensLab): ...` — cómo se podría usar para vender un servicio.
  - `A quién ofrecerlo: ...` — qué tipos de negocio serían clientes.
- Al agregar o quitar algo, actualiza también `CATALOGO.md` (clasificación por tema y tipo).

## Antes de cada commit

```bash
python3 scripts/validate.py
python3 scripts/build_marketplace.py
```

Si cambias una skill, sube su `metadata.version`.
