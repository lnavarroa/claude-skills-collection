#!/usr/bin/env python3
"""Valida todas las skills de skills/<nombre>/SKILL.md.

Uso: python3 scripts/validate.py [nombre ...]
Sale con código 1 si alguna skill tiene errores.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:  # pragma: no cover
    sys.exit("Falta PyYAML. Debian/Ubuntu: sudo apt install python3-yaml · Windows/otros: pip install pyyaml")

ROOT = Path(__file__).resolve().parent.parent
SKILLS_DIR = ROOT / "skills"
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
ALLOWED_KEYS = {"name", "description", "license", "allowed-tools", "metadata", "compatibility"}
MAX_BODY_LINES = 500


def parse_frontmatter(text: str) -> tuple[dict, str]:
    if not text.startswith("---\n"):
        raise ValueError("SKILL.md debe empezar con '---' (frontmatter YAML)")
    end = text.find("\n---", 4)
    if end == -1:
        raise ValueError("frontmatter sin cierre '---'")
    data = yaml.safe_load(text[4:end]) or {}
    if not isinstance(data, dict):
        raise ValueError("el frontmatter debe ser un mapa YAML")
    return data, text[end + 4:]


def validate(skill_dir: Path) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    md = skill_dir / "SKILL.md"
    if not md.is_file():
        return [f"falta {md.relative_to(ROOT)}"], warnings

    raw = md.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        errors.append("SKILL.md tiene BOM UTF-8; guárdalo sin BOM")
        raw = raw[3:]
    try:
        fm, body = parse_frontmatter(raw.decode("utf-8"))
    except (ValueError, yaml.YAMLError) as exc:
        return [str(exc)], warnings

    name = fm.get("name")
    desc = fm.get("description")

    if not isinstance(name, str) or not name:
        errors.append("falta 'name'")
    else:
        if not NAME_RE.fullmatch(name) or len(name) > 64:
            errors.append(f"name '{name}' debe ser kebab-case (a-z, 0-9, -) y ≤ 64 caracteres")
        if "claude" in name or "anthropic" in name:
            errors.append("name no puede contener 'claude' ni 'anthropic'")
        if name != skill_dir.name:
            errors.append(f"name '{name}' no coincide con la carpeta '{skill_dir.name}'")

    if not isinstance(desc, str) or not desc.strip():
        errors.append("falta 'description'")
    else:
        if len(desc) > 1024:
            errors.append(f"description tiene {len(desc)} caracteres (máx. 1024)")
        if "<" in desc or ">" in desc:
            errors.append("description no puede contener < ni >")
        if len(desc) < 40:
            warnings.append("description muy corta: di qué hace y cuándo usarla")

    unknown = set(fm) - ALLOWED_KEYS
    if unknown:
        warnings.append(f"claves de frontmatter no estándar: {', '.join(sorted(unknown))}")

    meta = fm.get("metadata") or {}
    if not isinstance(meta, dict) or not meta.get("category"):
        warnings.append("sin metadata.category: irá al plugin 'core'")

    lines = body.count("\n")
    if lines > MAX_BODY_LINES:
        warnings.append(f"el cuerpo tiene {lines} líneas; mueve detalle a references/")

    return errors, warnings


def main(argv: list[str]) -> int:
    if argv:
        dirs = [SKILLS_DIR / n for n in argv]
    else:
        dirs = sorted(p for p in SKILLS_DIR.iterdir() if p.is_dir())
    if not dirs:
        print("No hay skills en skills/")
        return 0

    failed = 0
    for d in dirs:
        errors, warnings = validate(d)
        status = "✗" if errors else "✓"
        print(f"{status} {d.name}")
        for e in errors:
            print(f"    error: {e}")
        for w in warnings:
            print(f"    aviso: {w}")
        failed += bool(errors)

    print(f"\n{len(dirs) - failed}/{len(dirs)} skills válidas")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
