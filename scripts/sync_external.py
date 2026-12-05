#!/usr/bin/env python3
"""Importa a external/ las skills de GitHub listadas en external-skills.yaml.

Uso:
  python3 scripts/sync_external.py            # descarga/actualiza todas
  python3 scripts/sync_external.py --update   # ignora los commits fijados y trae lo último
  python3 scripts/sync_external.py --list     # muestra lo que hay en el lock

Por defecto respeta el commit guardado en external-skills.lock.json, así que
volver a correrlo es reproducible. Con --update avanza al último commit de cada ref.
Las skills que ya no estén en el YAML se eliminan de external/.
"""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parent))
from validate import parse_frontmatter  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "external-skills.yaml"
LOCK = ROOT / "external-skills.lock.json"
DEST = ROOT / "external"
OWN = ROOT / "skills"
DEFAULT_CATEGORY = "externas"
URL_RE = re.compile(
    r"^(?:https?://)?github\.com/(?P<owner>[\w.-]+)/(?P<repo>[\w.-]+?)(?:\.git)?"
    r"(?:/(?:tree|blob)/(?P<ref>[^/]+)(?:/(?P<path>.*?))?)?/?$"
)
LICENSE_NAMES = ("LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING")


def parse_entry(entry) -> dict:
    if isinstance(entry, str):
        entry = {"url": entry}
    m = URL_RE.match(entry["url"].strip())
    if not m:
        raise ValueError(f"no reconozco el link de GitHub: {entry['url']}")
    path = (entry.get("path") or m["path"] or "").strip("/")
    if path.endswith("SKILL.md"):
        path = path.rsplit("/", 1)[0] if "/" in path else ""
    return {
        "url": entry["url"].strip(),
        "repo": f"{m['owner']}/{m['repo']}",
        "ref": entry.get("ref") or m["ref"],
        "path": path,
        "category": entry.get("category", DEFAULT_CATEGORY),
        "include": set(entry.get("include") or []),
    }


def git(*args: str, cwd: Path | None = None) -> str:
    return subprocess.run(["git", *args], cwd=cwd, check=True, text=True,
                          capture_output=True).stdout.strip()


def fetch(repo: str, ref: str | None, commit: str | None, into: Path) -> str:
    """Clona superficialmente el repo y deja checkout en commit (si hay) o en ref."""
    url = f"https://github.com/{repo}.git"
    git("init", "-q", str(into))
    git("remote", "add", "origin", url, cwd=into)
    target = commit or ref or "HEAD"
    try:
        git("fetch", "-q", "--depth", "1", "origin", target, cwd=into)
    except subprocess.CalledProcessError:
        if not commit:
            raise
        print(f"    ! no pude traer el commit fijado {commit[:10]}; uso {ref or 'HEAD'}")
        git("fetch", "-q", "--depth", "1", "origin", ref or "HEAD", cwd=into)
    git("checkout", "-q", "FETCH_HEAD", cwd=into)
    return git("rev-parse", "HEAD", cwd=into)


def find_skills(base: Path) -> list[Path]:
    if (base / "SKILL.md").is_file():
        return [base]
    found = []
    for md in sorted(base.rglob("SKILL.md")):
        rel = md.relative_to(base)
        if any(p.startswith(".") or p in ("node_modules", "template", "templates") for p in rel.parts):
            continue
        if len(rel.parts) <= 5:
            found.append(md.parent)
    return found


def skill_name(d: Path) -> str:
    try:
        fm, _ = parse_frontmatter((d / "SKILL.md").read_text(encoding="utf-8-sig"))
        if isinstance(fm.get("name"), str) and fm["name"].strip():
            return fm["name"].strip()
    except Exception:  # noqa: BLE001
        pass
    return d.name


def repo_license(checkout: Path) -> Path | None:
    for n in LICENSE_NAMES:
        if (checkout / n).is_file():
            return checkout / n
    return None


def main(argv: list[str]) -> int:
    old_lock = json.loads(LOCK.read_text(encoding="utf-8")) if LOCK.exists() else {}
    if "--list" in argv:
        for name, info in sorted(old_lock.items()):
            print(f"  {name:28} {info['category']:10} {info['repo']}@{info['commit'][:10]}")
        return 0
    update = "--update" in argv

    config = yaml.safe_load(CONFIG.read_text(encoding="utf-8")) or {}
    entries = [parse_entry(e) for e in (config.get("skills") or [])]
    own = {p.name for p in OWN.iterdir() if p.is_dir()} if OWN.exists() else set()

    new_lock: dict[str, dict] = {}
    DEST.mkdir(exist_ok=True)
    errors = 0

    for e in entries:
        print(f"→ {e['repo']}/{e['path'] or ''} ({e['ref'] or 'rama por defecto'})")
        pinned = None
        if not update:
            pins = {i["commit"] for i in old_lock.values()
                    if i["repo"] == e["repo"] and i.get("ref") == e["ref"] and i.get("path_in_repo", "").startswith(e["path"])}
            pinned = pins.pop() if len(pins) == 1 else None
        with tempfile.TemporaryDirectory() as tmp:
            checkout = Path(tmp) / "repo"
            try:
                commit = fetch(e["repo"], e["ref"], pinned, checkout)
            except subprocess.CalledProcessError as exc:
                print(f"    ✗ no pude descargar: {exc.stderr.strip()}")
                errors += 1
                # conserva lo que ya había de este repo
                for n, i in old_lock.items():
                    if i["url"] == e["url"]:
                        new_lock[n] = i
                continue
            base = checkout / e["path"]
            if not base.is_dir():
                print(f"    ✗ la ruta '{e['path']}' no existe en {e['repo']}")
                errors += 1
                continue
            skills = find_skills(base)
            if not skills:
                print("    ✗ no encontré ningún SKILL.md")
                errors += 1
                continue
            lic = repo_license(checkout)
            for d in skills:
                name = skill_name(d)
                if e["include"] and name not in e["include"] and d.name not in e["include"]:
                    continue
                if name in own:
                    print(f"    ✗ {name}: ya existe en skills/ (propia); renómbrala o quítala del YAML")
                    errors += 1
                    continue
                if name in new_lock:
                    print(f"    ✗ {name}: duplicada (también viene de {new_lock[name]['repo']})")
                    errors += 1
                    continue
                target = DEST / name
                shutil.rmtree(target, ignore_errors=True)
                shutil.copytree(d, target, ignore=shutil.ignore_patterns(".git", "__pycache__", "*.pyc", ".DS_Store"))
                own_lic = next((n for n in LICENSE_NAMES if (target / n).exists()), None)
                if lic and not own_lic:
                    shutil.copy2(lic, target / "LICENSE")
                    own_lic = "LICENSE"
                new_lock[name] = {
                    "url": e["url"],
                    "repo": e["repo"],
                    "ref": e["ref"],
                    "path_in_repo": str(d.relative_to(checkout)),
                    "commit": commit,
                    "category": e["category"],
                    "license": own_lic,
                }
                changed = old_lock.get(name, {}).get("commit") != commit
                print(f"    {'+' if name not in old_lock else ('↑' if changed else '=')} {name} @ {commit[:10]}"
                      + ("" if own_lic else "  (sin LICENSE: revisa si puedes redistribuirla)"))

    for gone in sorted(set(old_lock) - set(new_lock)):
        shutil.rmtree(DEST / gone, ignore_errors=True)
        print(f"  − {gone} (ya no está en el YAML)")

    LOCK.write_text(json.dumps(dict(sorted(new_lock.items())), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"\n{len(new_lock)} skills externas. Ahora: python3 scripts/build_marketplace.py")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
