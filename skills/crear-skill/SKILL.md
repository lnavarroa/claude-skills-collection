---
name: crear-skill
description: Crea o mejora una skill para la colección claude-skills-collection de Luis. Úsala cuando el usuario pida crear una skill nueva, convertir un flujo de trabajo repetido en skill, o revisar si una skill existente cumple las convenciones del repositorio.
metadata:
  category: core
  version: 0.1.0
---

# Crear una skill para la colección

Esta skill guía la creación de skills que funcionen igual en Claude Code (global, por proyecto o vía plugin), en claude.ai y en la API.

## 1. Entender la tarea

Antes de escribir nada, aclara con el usuario (o deduce del contexto):

- Qué tarea concreta resuelve y con qué frases la pediría alguien.
- Qué salida produce (archivo, código, texto, comandos).
- Si necesita scripts, plantillas o documentación de referencia.
- En qué categoría (plugin) encaja: mira las categorías existentes en `.claude-plugin/marketplace.json`.

## 2. Elegir el nombre

- kebab-case, solo `a-z`, `0-9` y `-`, máximo 64 caracteres.
- No puede contener `claude` ni `anthropic`.
- El nombre de la carpeta debe ser idéntico al campo `name`.

## 3. Escribir el `description`

Es lo que decide si Claude carga la skill, así que es la parte más importante:

- Di **qué hace** y **cuándo usarla**, en tercera persona.
- Incluye las palabras clave que usaría el usuario ("revisa mi PR", "genera el informe", etc.).
- Máximo 1024 caracteres, sin `<` ni `>`.

## 4. Crear los archivos

Copia `templates/SKILL.template.md` a `skills/<nombre>/SKILL.md` y complétalo:

- El cuerpo de `SKILL.md` debe ser breve (idealmente menos de 500 líneas).
- Lo largo va en `references/*.md` y se enlaza desde `SKILL.md` diciendo cuándo leerlo.
- Lo determinista va en `scripts/` (Python o bash) para que Claude lo ejecute en vez de reescribirlo.
- Rellena `metadata.category` y `metadata.version`.

## 5. Validar y registrar

Desde la raíz del repositorio:

```bash
python3 scripts/validate.py            # revisa nombre, description y estructura
python3 scripts/build_marketplace.py   # agrega la skill al plugin de su categoría
```

Si `claude` está instalado, ejecuta también `claude plugin validate .`.

## 6. Probar

- Instálala localmente: `./scripts/install.sh --link <nombre>` y abre una sesión nueva de Claude Code.
- Haz una petición realista y confirma que la skill se activa sola.
- Si no se activa, mejora el `description` antes que el cuerpo.

## 7. Commit

Un commit por skill: `feat(skills): agrega <nombre>`.
