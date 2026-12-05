# claude-skills-collection

Colección personal de skills (formato Agent Skills) de Luis. El mismo `skills/<nombre>/SKILL.md` se usa en Claude Code, claude.ai y la API.

## Estructura

- `skills/<nombre>/SKILL.md` — una carpeta por skill; `references/`, `scripts/` y `assets/` opcionales dentro.
- `templates/SKILL.template.md` — punto de partida para skills nuevas.
- `collection.json` — nombre del marketplace y descripción de cada categoría.
- `.claude-plugin/marketplace.json` — **generado**; no editarlo a mano.
- `scripts/` — `validate.py`, `build_marketplace.py`, `install.sh`, `package.sh`.

## Convenciones

- Nombre de skill: kebab-case, ≤ 64 caracteres, igual al nombre de la carpeta, sin `claude` ni `anthropic`.
- `description`: qué hace y cuándo usarla, ≤ 1024 caracteres, sin `<` ni `>`.
- Toda skill declara `metadata.category` (una clave de `collection.json`) y `metadata.version`.
- Documentación y skills en español salvo que la skill lo requiera.
- Para crear una skill, sigue `skills/crear-skill/SKILL.md`.

## Antes de cada commit

```bash
python3 scripts/validate.py
python3 scripts/build_marketplace.py
```

Si cambias una skill, sube su `metadata.version`.
