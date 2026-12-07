# Referencias de pago en YouTube (para interpretar los resultados)

Datos públicos de terceros: YouTube no publica RPM por nicho. Sirven para comparar, no para prometer ingresos.
Revisados en diciembre de 2026.

## RPM de videos largos por categoría

Fuente: AIR Media-Tech, 300 canales, 3.595 meses-canal monetizados, mayo 2025 – mayo 2026, datos de YouTube Studio.
https://air.io/en/air-data-findings/which-youtube-niche-makes-the-most-money-in-2026-ranked-by-real-rpm-and-cpm

| Categoría | RPM mediano | Rango típico (P25–P75) |
|---|---|---|
| Education & Science | $10.22 | $2.31 – $19.50 |
| Transport* | $5.69 | $3.17 – $9.81 |
| Lifestyle | $2.98 | $1.77 – $5.24 |
| News & Politics* | $2.60 | $1.79 – $3.62 |
| Entertainment | $2.43 | $0.88 – $5.02 |
| Crafting & Handmade | $2.39 | $1.00 – $3.90 |
| Gadgets & Tech | $2.33 | $0.70 – $3.71 |
| Music | $2.28 | $1.35 – $4.16 |
| Food & Cooking* | $2.25 | $1.50 – $3.11 |
| Gaming | $2.05 | $0.70 – $3.62 |
| Business & Finance* | $2.01 | $0.73 – $5.17 |
| Health & Sport | $1.23 | $0.72 – $1.53 |
| Kids & Teens | $0.33 | $0.16 – $0.88 |

\* Menos de 10 canales en la muestra: tomar como orientación.
Ojo con Finanzas: otras fuentes (vidIQ, upGrowth) la ponen como la categoría que más paga con público de EE. UU.
($8–$25 RPM); en la muestra de AIR sale baja. Si el público es de EE. UU., probablemente rinde más que la tabla.

## Shorts

- Los Shorts pagan entre $0.02 y $1.48 por 1.000 vistas según el nicho: entre 3% y 14% de lo que paga un video largo.
- Se necesitan entre 11.000 y 34.000 vistas de Shorts para ganar lo que dan 1.000 vistas de un video largo.
- Conclusión práctica: los Shorts sirven para crecer y llegar al umbral de 10M (20M desde feb-2027) vistas;
  la plata está en los videos largos.

## RPM por país del público (todas las categorías)

Fuente: Lenos (citado por lenostube.com, feb-2026). CPM = lo que paga el anunciante; RPM = lo que recibe el creador.

| País | CPM | RPM |
|---|---|---|
| Australia | $36.21 | $11.95 |
| Estados Unidos | $32.75 | $10.81 |
| Canadá | $29.15 | $9.62 |
| Reino Unido | $21.59 | $7.12 |
| Alemania | $18.79 | $6.20 |
| España | $14.22 | $3.91 |
| México | $1.41 | $0.62 |
| Brasil | $1.14 | $0.58 |
| India | $0.83 | $0.46 |

Chile: entre $0.50 y $1.50 de CPM (Infobae, jun-2026).

**Factor de idioma** (en `nichos.json`): el contenido en español lo ve sobre todo público de México y Latinoamérica
(RPM ~$0.6), con una parte de España (~$3.9) y de hispanos en EE. UU. (~$10.8). Por eso se usa `es = 0.3`
frente a `en = 1.0`. Es una aproximación gruesa: cámbiala con `--factor-es` si tienes datos de tu propio canal.

## Requisitos para monetizar (YouTube Partner Program)

- Hasta el 31-ene-2027: 1.000 suscriptores + 4.000 horas de visualización (12 meses) o 10M vistas de Shorts (90 días).
- Desde el 1-feb-2027 (canales nuevos): 1.000 suscriptores + 8.000 horas o 20M vistas de Shorts.
- Nivel inicial (aportes de fans, no anuncios): 500 suscriptores, 3 videos en 90 días y 3.000 horas o 3M vistas de Shorts.
- Disponible en Chile.

## Política de contenido "inauthentic" (importa si los videos se hacen con IA)

YouTube no monetiza (actualización de julio de 2026):
1. Contenido genérico o repetitivo: hecho con plantillas, casi idéntico entre videos, sin aporte propio.
2. Contenido "off-putting": manipulador o angustiante para atraer clics (p. ej. rescates de animales falsos).
3. Personas creadas con IA hablando de temas sensibles (salud, finanzas).

La IA está permitida; lo que se castiga es producir en masa sin aporte original. Para un canal con videos
generados por código o IA: guion propio, enfoque propio y variedad real entre videos.
