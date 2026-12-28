---
name: buscar-nichos
description: Busca y compara nichos de contenido para YouTube midiendo visualizaciones reales con yt-dlp (vistas por día, tamaño de los canales, peso de los Shorts) y cruzándolas con cuánto paga cada nicho y cada idioma. Úsala cuando el usuario pregunte qué nicho elegir para monetizar, qué temas tienen más visualizaciones, si un nicho está saturado o si conviene publicar en inglés o en español.
metadata:
  category: negocio
  version: 0.2.0
---

# Buscar nichos para monetizar en YouTube

Combina dos cosas: **cuántas vistas tiene un nicho** (medido en vivo con yt-dlp) y **cuánto paga cada vista**
(RPM de referencia por categoría e idioma). Un nicho con muchas vistas que paga poco puede rendir menos que
uno mediano que paga bien.

## 1. Preparar

- Comprueba que esté yt-dlp: `yt-dlp --version`. Si falta: `pipx install yt-dlp` (en Windows: `winget install yt-dlp.yt-dlp`).
  Si es viejo y falla, actualízalo: `pipx upgrade yt-dlp`.
- Lee `references/rpm.md` antes de interpretar resultados: trae el RPM por categoría y país, los requisitos de
  monetización y la política de YouTube sobre contenido hecho con IA.

## 2. Definir los nichos

- Por defecto se usan los nichos de `references/nichos.json` (ciencia, historia, IA, programación, autos,
  aviación, finanzas, negocios, productividad, cocina, curiosidades), cada uno con una búsqueda en inglés y otra en español.
- Si el usuario tiene ideas propias, crea un JSON con el mismo formato (clave, nombre, categoria, rpm_ref y
  queries por idioma) tomando el `rpm_ref` de la categoría que corresponda en `references/rpm.md`.
- Escribe las búsquedas como las escribiría un espectador ("how cars work", no "automotive content").

## 3. Medir

Desde la carpeta de la skill (o con la ruta completa al script):

```bash
python3 scripts/nichos.py                         # todos los nichos, 30 videos por búsqueda
python3 scripts/nichos.py --solo ciencia,autos    # solo algunos
python3 scripts/nichos.py --nichos mis-nichos.json --out resultados-diciembre
python3 scripts/nichos.py --recientes             # solo videos de los últimos 180 días: demanda actual
python3 scripts/nichos.py --recientes --dias 90   # ventana más corta
python3 scripts/nichos.py --reusar                # vuelve a calcular sin descargar de nuevo
```

Tarda varios minutos (lee la metadata de cada video). Con `--recientes` busca el triple de resultados y se queda
con los subidos dentro de la ventana; YouTube ya no permite ordenar la búsqueda por fecha, por eso se filtra aquí.
Mira la columna **Videos**: si un nicho queda con menos de ~8 videos recientes, su fila es poco confiable
(o el nicho tiene poca producción nueva, lo que también es información). Deja `resumen.md`, `resumen.csv` y el JSON crudo en la carpeta `--out`.

## 4. Interpretar

Columnas clave del resumen:

- **Vistas/día**: vistas de cada video divididas por sus días publicado (mediana). Compara nichos de forma justa entre videos nuevos y viejos.
- **Vistas/sub**: vistas del video ÷ suscriptores del canal. Sobre 1 significa que el nicho lleva videos más allá de la audiencia propia del canal: buena señal para un canal nuevo.
- **% canales <100k** y **Chicos ≥100k vistas**: si canales chicos aparecen arriba y logran 100k vistas, el nicho no está cerrado por los grandes.
- **% Shorts**: cuánto del nicho es formato corto. Ayuda a crecer, pero los Shorts pagan entre 3% y 14% de un video largo.
- **USD/mes/video**: estimación para comparar, no una promesa. Los resultados de búsqueda son los videos más exitosos del tema.

Regla práctica para recomendar: prioriza nichos con vistas/día altas **y** RPM alto **y** presencia de canales chicos;
descarta los que solo tienen canales gigantes arriba. Repite la medición con `--recientes` para confirmar que la demanda es actual.

## 5. Recomendar

Entrega al usuario:

1. Un top 3 de nichos con el porqué (vistas, pago, competencia) en una tabla.
2. Idioma recomendado: inglés suele pagar ~3 veces más; español tiene menos competencia. Dilo con los números medidos.
3. Formato: Shorts para crecer + videos largos (8+ min) para cobrar.
4. Riesgos de la política de YouTube si los videos se hacen con IA (`references/rpm.md`): nada de plantillas repetidas,
   ni personas de IA en salud o finanzas.
5. Siguiente paso: 3 ideas concretas de videos para el nicho elegido.

No inventes cifras: si yt-dlp falla o una búsqueda trae pocos videos, dilo y mide de nuevo.
