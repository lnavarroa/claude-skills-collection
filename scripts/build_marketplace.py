#!/usr/bin/env python3
"""Regenera .claude-plugin/marketplace.json a partir de skills/ y external/.

Cada valor distinto de metadata.category se convierte en un plugin
(core, dev, academico, ...). Las skills sin categoría van a 'core'.
Además se publica un plugin 'all' con todas las skills.

Uso: python3 scripts/build_marketplace.py [--check]
  --check  no escribe; sale con código 1 si el archivo está desactualizado (para CI).
"""
from __future__ import annotations

import json
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from validate import parse_frontmatter  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SKILLS_DIR = ROOT / "skills"
OUT = ROOT / ".claude-plugin" / "marketplace.json"
CONFIG = ROOT / "collection.json"
LOCK = ROOT / "external-skills.lock.json"


def load_skills() -> dict[str, list[str]]:
    groups: dict[str, list[str]] = defaultdict(list)
    for d in sorted(p for p in SKILLS_DIR.iterdir() if (p / "SKILL.md").is_file()):
        fm, _ = parse_frontmatter((d / "SKILL.md").read_text(encoding="utf-8-sig"))
        meta = fm.get("metadata") or {}
        category = (meta.get("category") if isinstance(meta, dict) else None) or "core"
        groups[str(category)].append(f"./skills/{d.name}")
    # Skills de terceros importadas con sync_external.py
    lock = json.loads(LOCK.read_text(encoding="utf-8")) if LOCK.exists() else {}
    for name, info in sorted(lock.items()):
        if (ROOT / "external" / name / "SKILL.md").is_file():
            groups[info.get("category") or "externas"].append(f"./external/{name}")
    return groups


def build() -> dict:
    config = json.loads(CONFIG.read_text(encoding="utf-8"))
    descriptions: dict[str, str] = config.get("categories", {})
    groups = load_skills()

    plugins = []
    for category in sorted(groups):
        plugins.append({
            "name": category,
            "description": descriptions.get(category, f"Skills de la categoría {category}"),
            "source": "./",
            "strict": False,
            "skills": groups[category],
        })
    all_skills = sorted(s for paths in groups.values() for s in paths)
    if all_skills:
        plugins.append({
            "name": "all",
            "description": "Todas las skills de la colección en un solo plugin",
            "source": "./",
            "strict": False,
            "skills": all_skills,
        })

    return {
        "$schema": "https://json.schemastore.org/claude-code-marketplace.json",
        "name": config["marketplace"]["name"],
        "description": config["marketplace"]["description"],
        "owner": config["marketplace"]["owner"],
        "plugins": plugins,
    }


def main(argv: list[str]) -> int:
    text = json.dumps(build(), indent=2, ensure_ascii=False) + "\n"
    if "--check" in argv:
        current = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
        if current != text:
            print("marketplace.json desactualizado: ejecuta python3 scripts/build_marketplace.py")
            return 1
        print("marketplace.json al día")
        return 0
    OUT.write_text(text, encoding="utf-8")
    print(f"Escrito {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
