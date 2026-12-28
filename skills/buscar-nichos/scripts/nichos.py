#!/usr/bin/env python3
"""Mide en YouTube cuántas visualizaciones tienen distintos nichos, usando yt-dlp.

Para cada nicho busca los primeros N videos (en inglés y en español), lee sus
cifras públicas y calcula métricas comparables. No usa API keys ni cuentas.

Uso:
  python3 nichos.py                          # nichos por defecto (references/nichos.json)
  python3 nichos.py --nichos mis.json        # otra lista de nichos
  python3 nichos.py --solo ia-tecnologia,ciencia --n 20
  python3 nichos.py --recientes              # solo videos de los últimos 180 días (--dias para cambiarlo)
  python3 nichos.py --reusar                 # no vuelve a descargar lo que ya está en --out

Salida: tabla en pantalla + <out>/resumen.csv + <out>/resumen.md + JSON crudo por búsqueda.

Requiere yt-dlp en el PATH (pipx install yt-dlp).
"""
from __future__ import annotations

import argparse
import csv
import json
import shutil
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import date, datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT_NICHOS = HERE.parent / "references" / "nichos.json"
SHORT_MAX_SECONDS = 180          # YouTube acepta Shorts de hasta 3 minutos
SMALL_CHANNEL_SUBS = 100_000     # "canal chico" para medir si se puede entrar
SHORTS_RPM_FACTOR = 0.08         # un Short paga ~3-14% de un video largo por vista (AIR, 274 canales)


def run_search(query: str, n: int, timeout: int) -> list[dict]:
    """Devuelve la metadata completa de los primeros n resultados de la búsqueda (orden: relevancia)."""
    cmd = ["yt-dlp", "-j", "--skip-download", "--no-warnings", "--ignore-errors",
           "--no-playlist", f"ytsearch{n}:{query}"]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    videos = []
    for line in proc.stdout.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            videos.append(json.loads(line))
        except json.JSONDecodeError:
            continue
    if not videos and proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else "yt-dlp falló")
    return videos


def slim(v: dict) -> dict:
    """Solo los campos que usamos (el JSON completo de yt-dlp es enorme)."""
    keys = ("id", "title", "channel", "channel_id", "channel_follower_count", "view_count",
            "like_count", "comment_count", "duration", "upload_date", "webpage_url")
    return {k: v.get(k) for k in keys}


def days_since(upload_date: str | None, today: date) -> int | None:
    if not upload_date:
        return None
    try:
        d = datetime.strptime(upload_date, "%Y%m%d").date()
    except ValueError:
        return None
    return max(1, (today - d).days)


def median(xs: list[float]) -> float | None:
    xs = [x for x in xs if x is not None]
    return statistics.median(xs) if xs else None


def is_short(v: dict) -> bool:
    return isinstance(v.get("duration"), (int, float)) and v["duration"] <= SHORT_MAX_SECONDS


def analyze(videos: list[dict], today: date | None = None, rpm: float | None = None,
            lang_factor: float = 1.0) -> dict:
    """Métricas de un conjunto de videos de una búsqueda."""
    today = today or date.today()
    vids = [v for v in videos if isinstance(v.get("view_count"), int)]
    if not vids:
        return {"videos": 0}
    views = [v["view_count"] for v in vids]
    per_day, usd_month = [], []
    for v in vids:
        d = days_since(v.get("upload_date"), today)
        if d:
            vpd = v["view_count"] / d
            per_day.append(vpd)
            if rpm:
                eff = rpm * (SHORTS_RPM_FACTOR if is_short(v) else 1.0) * lang_factor
                usd_month.append(vpd * 30 * eff / 1000)
    subs = [v["channel_follower_count"] for v in vids if isinstance(v.get("channel_follower_count"), int)]
    ratios = [v["view_count"] / v["channel_follower_count"] for v in vids
              if isinstance(v.get("channel_follower_count"), int) and v["channel_follower_count"] > 0]
    shorts = [v for v in vids if is_short(v)]
    small = [v for v in vids if isinstance(v.get("channel_follower_count"), int)
             and v["channel_follower_count"] < SMALL_CHANNEL_SUBS]
    small_hits = [v for v in small if v["view_count"] >= 100_000]
    eng = [((v.get("like_count") or 0) + (v.get("comment_count") or 0)) / v["view_count"]
           for v in vids if v["view_count"] > 0]
    channels = {v.get("channel_id") for v in vids if v.get("channel_id")}
    return {
        "videos": len(vids),
        "canales": len(channels),
        "vistas_mediana": median(views),
        "vistas_dia_mediana": median(per_day),
        "subs_mediana": median(subs),
        "vistas_por_sub_mediana": median(ratios),
        "pct_shorts": round(100 * len(shorts) / len(vids)),
        "pct_canales_chicos": round(100 * len(small) / len(vids)),
        "chicos_con_100k": len(small_hits),
        "engagement_pct": round(100 * median(eng), 2) if eng else None,
        "usd_mes_por_video_aprox": round(median(usd_month), 2) if usd_month else None,
    }


def fmt_num(x) -> str:
    if x is None:
        return "-"
    if isinstance(x, float) and x < 10:
        return f"{x:.2f}"
    x = float(x)
    for unit, div in (("M", 1e6), ("k", 1e3)):
        if x >= div:
            return f"{x / div:.1f}{unit}"
    return f"{x:.0f}"


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--nichos", type=Path, default=DEFAULT_NICHOS, help="JSON con la lista de nichos")
    ap.add_argument("--solo", help="claves de nichos separadas por coma")
    ap.add_argument("--idiomas", default="en,es", help="idiomas a medir (claves de 'queries' en el JSON)")
    ap.add_argument("--n", type=int, default=30, help="videos por búsqueda (default 30)")
    ap.add_argument("--recientes", action="store_true",
                    help="medir solo videos subidos en los últimos --dias (busca 3×N resultados y filtra por fecha)")
    ap.add_argument("--dias", type=int, default=180, help="ventana de --recientes en días (default 180)")
    ap.add_argument("--workers", type=int, default=4, help="búsquedas en paralelo (default 4)")
    ap.add_argument("--timeout", type=int, default=600, help="segundos máximos por búsqueda")
    ap.add_argument("--out", type=Path, default=Path("nichos-resultados"), help="carpeta de salida")
    ap.add_argument("--reusar", action="store_true", help="usar el JSON ya descargado si existe")
    ap.add_argument("--factor-es", type=float, default=None,
                    help="multiplicador de RPM para público hispanohablante (default: el del JSON)")
    args = ap.parse_args(argv)

    if not args.reusar and not shutil.which("yt-dlp"):
        print("✗ No encuentro yt-dlp. Instálalo con: pipx install yt-dlp", file=sys.stderr)
        return 1

    cfg = json.loads(args.nichos.read_text(encoding="utf-8"))
    nichos = cfg["nichos"]
    lang_factor = dict(cfg.get("factor_idioma", {}))
    if args.factor_es is not None:
        lang_factor["es"] = args.factor_es
    if args.solo:
        wanted = {s.strip() for s in args.solo.split(",")}
        nichos = [n for n in nichos if n["clave"] in wanted]
    langs = [l.strip() for l in args.idiomas.split(",") if l.strip()]
    args.out.mkdir(parents=True, exist_ok=True)
    raw_dir = args.out / "crudo"
    raw_dir.mkdir(exist_ok=True)

    jobs = []
    for n in nichos:
        for lang in langs:
            q = n.get("queries", {}).get(lang)
            if q:
                jobs.append((n, lang, q))
    if not jobs:
        print("✗ No hay búsquedas que hacer (revisa --solo / --idiomas).", file=sys.stderr)
        return 1
    fetch_n = args.n * 3 if args.recientes else args.n
    print(f"{len(jobs)} búsquedas × {fetch_n} videos"
          f"{f' (se analizan solo los de los últimos {args.dias} días)' if args.recientes else ''}. "
          f"Esto puede tardar varios minutos…", flush=True)
    cutoff = date.today().toordinal() - args.dias

    def recent(v: dict) -> bool:
        try:
            return datetime.strptime(v.get("upload_date") or "", "%Y%m%d").date().toordinal() >= cutoff
        except ValueError:
            return False

    def work(job):
        n, lang, q = job
        f = raw_dir / f"{n['clave']}-{lang}-{fetch_n}.json"
        if args.reusar and f.exists():
            vids = json.loads(f.read_text(encoding="utf-8"))
        else:
            vids = [slim(v) for v in run_search(q, fetch_n, args.timeout)]
            f.write_text(json.dumps(vids, ensure_ascii=False, indent=1), encoding="utf-8")
        if args.recientes:
            vids = [v for v in vids if recent(v)]
        return job, vids

    rows = []
    with ThreadPoolExecutor(max_workers=max(1, args.workers)) as ex:
        futs = [ex.submit(work, j) for j in jobs]
        for fut in as_completed(futs):
            try:
                (n, lang, q), vids = fut.result()
            except Exception as e:  # noqa: BLE001
                print(f"  ✗ error: {e}", flush=True)
                continue
            rpm = n.get("rpm_ref")
            factor = lang_factor.get(lang, 1.0)
            m = analyze(vids, rpm=rpm, lang_factor=factor)
            rows.append({"nicho": n["clave"], "nombre": n.get("nombre", n["clave"]), "idioma": lang,
                         "busqueda": q, "rpm_ref": rpm, "factor_idioma": factor, **m})
            print(f"  ✓ {n['clave']} [{lang}] {m.get('videos', 0)} videos", flush=True)

    if not rows:
        print(f"\n✗ Fallaron las {len(jobs)} búsquedas; no escribo resumen. Revisa el error de arriba "
              "y prueba actualizar yt-dlp (pipx upgrade yt-dlp).", file=sys.stderr)
        return 1
    if len(rows) < len(jobs):
        print(f"\n! {len(jobs) - len(rows)} de {len(jobs)} búsquedas fallaron; el resumen incluye solo las demás.")

    rows.sort(key=lambda r: (r.get("usd_mes_por_video_aprox") or 0), reverse=True)

    cols = ["nicho", "idioma", "videos", "vistas_mediana", "vistas_dia_mediana", "subs_mediana",
            "vistas_por_sub_mediana", "pct_canales_chicos", "chicos_con_100k", "pct_shorts",
            "engagement_pct", "rpm_ref", "factor_idioma", "usd_mes_por_video_aprox", "busqueda"]
    with (args.out / "resumen.csv").open("w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)

    head = ["Nicho", "Idioma", "Videos", "Vistas (mediana)", "Vistas/día", "Subs canal", "Vistas/sub",
            "% canales <100k", "Chicos ≥100k vistas", "% Shorts", "RPM ref", "USD/mes/video*"]
    lines = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    for r in rows:
        lines.append("| " + " | ".join([
            r["nombre"], r["idioma"], str(r.get("videos", 0)), fmt_num(r.get("vistas_mediana")), fmt_num(r.get("vistas_dia_mediana")),
            fmt_num(r.get("subs_mediana")), fmt_num(r.get("vistas_por_sub_mediana")),
            f"{r.get('pct_canales_chicos', '-')}%", str(r.get("chicos_con_100k", "-")),
            f"{r.get('pct_shorts', '-')}%", f"${r['rpm_ref']}" if r.get("rpm_ref") else "-",
            f"${r['usd_mes_por_video_aprox']:,.0f}" if r.get("usd_mes_por_video_aprox") is not None else "-",
        ]) + " |")
    note = ("\n*USD/mes/video = mediana, por video, de vistas por día × 30 × RPM de referencia del nicho × factor de idioma ÷ 1000 "
            f"(los Shorts cuentan al {SHORTS_RPM_FACTOR:.0%} del RPM). "
            "Es una estimación para COMPARAR nichos entre sí, no una promesa de ingresos: los videos de la búsqueda "
            "son los más exitosos del tema y el RPM real depende del país del público.\n")
    md = "\n".join(lines) + "\n" + note
    (args.out / "resumen.md").write_text(md, encoding="utf-8")
    print("\n" + md)
    print(f"Archivos en {args.out}/ (resumen.csv, resumen.md, crudo/)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
