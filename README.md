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
| [`buscar-nichos`](skills/buscar-nichos/SKILL.md) | negocio | Mide visualizaciones reales de nichos en YouTube (yt-dlp) y las cruza con el RPM por nicho e idioma |
| [`skill-creator`](external/skill-creator/SKILL.md) | core | Externa ([anthropics/skills](https://github.com/anthropics/skills)): crear, evaluar y mejorar skills |
| `brand-intake`, `launch-video`, `reel-export`… (15) | externas | Externas ([charlie947/motion-graphics-skills](https://github.com/charlie947/motion-graphics-skills)): motion graphics para lanzamientos; empezar por `brand-intake` |


Para ver todo clasificado por tema y tipo, abre [CATALOGO.md](CATALOGO.md).

Además, de terceros vía `plugins.yaml` (ver ahí qué hace cada uno): lemo-opuscar, gstack, pixelfx, ECC, ffmpeg-skill, hyperframes, founder-skill, Remotion, motion-video, youtube-strategy, taste-skill (diseño web), mattpocock-skills (ingeniería), agent-browser (navegador para agentes), career-ops (búsqueda de trabajo), marketing-skills (53 skills de marketing), anthropic-agent-skills (oficiales: Excel, Word, PowerPoint, PDF y más), first-customer-finder (primeros clientes), CLI-Anything (CLIs para cualquier programa), conectores MCP (Firecrawl, Playwright, PostHog, Perplexity, Composio, Unreal Engine de Epic, Superpowers), MCP for Blender, SpriteCook (sprites y animaciones para juegos), last30days (qué se habla de un tema en 30 días), claude-mem (memoria entre sesiones), ponytail (cambios mínimos) y Agent Reach (leer YouTube, Reddit y X), explainer-video (explainers 3D en código) y cinematic-skill (documentales narrados), roblox-dev-kit (entorno para juegos de Roblox), gsap-skills (animación web oficial de GreenSock), motion-skills (motion graphics), Impeccable (calidad de diseño), earshot (crear y escuchar sonidos; incluye real-sound), Codex de OpenAI (/codex:review, /codex:adversarial-review, /codex:rescue), Higgsfield (imagen/video IA y Virality Predictor), AutoClip (clips para redes), UIZZE anti-ui-slop (diseño que no parece hecho por IA), claude-video y claude-video-vision (Claude "ve" videos), cinecode, ghost-editor, claude-shorts, video-shotcraft, claude-animated-shorts (shorts animados 2D en mundo 3D), video-analyzer (Gemini para ver videos), upload-post (publicar en redes), video-use (editar video conversando), OpenMontage, Paperclip (equipo de agentes) AI Job Search (postulaciones con CV, carta y entrevista), open-yc-playbook (playbook de YC para los primeros 100 clientes), Claude Code Game Studios (estudio de videojuegos con agentes), ACE-Step 1.5 (genera música) y Audio2Face-3D SDK (animación facial desde audio, NVIDIA), Open Generative AI (estudio de imagen y video IA), Chatwoot (atención al cliente omnicanal), OpenProject (gestión de proyectos) y Cal.diy (agenda y reservas), Agent Video Toolkit (producción de video con IA) y Stickman Video Director (videos de monitos), eCommerce Skills de Nexscope (162 skills de e-commerce, como catálogo), FreeLLMAPI (planes gratis de IA en un solo endpoint), roblox-brain (23 skills de Roblox, por proyecto), roblox-project-template, ProfileStore y Fusion (referencia); y las herramientas yt-dlp, Whisper, MarkItDown (documentos a Markdown para ahorrar tokens), el CLI skills (buscar skills en skills.sh), TradingAgents (investigación financiera con agentes), faster-whisper, Browser Use, Docling, OpenHands, Hermes Agent, OpenWhispr (dictado por voz), AppFlowy (alternativa a Notion), Cap (grabar pantalla), claude-code-templates (catálogo de agentes, comandos y MCP), el CLI agent-reach, SkillSpector (escáner de seguridad de skills, NVIDIA), Roblox Studio MCP, Rokit, Rojo, Wally, selene, StyLua, luau-lsp y Blink, el CLI earshot y VoiceStudio (app de voz local; su skill está en `external/voicestudio`). Skills sueltas en `external/`: skill-creator, motion graphics, voicestudio, find-skills, opengame (juegos de navegador), cli-hub-meta-skill (catálogo CLI-Hub), sprite-stacking (pixel art 3D que gira), browser-use, docling, web-design-guidelines (revisión de UI y accesibilidad), video-lens (resumen de videos de YouTube), openwhispr-cli, cap, cap-demo, calcom-api y 8 de awesome-claude-skills de Composio (lead-research-assistant, competitive-ads-extractor, content-research-writer, domain-name-brainstormer, meeting-insights-analyzer, tailored-resume-generator, invoice-organizer, youtube-downloader) y 10 de e-commerce de Nexscope (dropshipping-product-research, shopify-dropshipping, product-description-generator, product-title-optimization, competitor-price-analysis, product-review-analysis, ecommerce-landing-page, tiktok-shop-trending-products, multichannel-ecommerce, profit-margin-calculator-shopify), 8 de YouTube de youtube-data-skills (trending-scanner, competitor-analyzer, topic-researcher, comment-miner, title-tag-optimizer, thumbnail-analyzer, channel-breakdown, content-strategist), skill-inspector y openverse-sfx (sonido con licencia desde Openverse).

## Configurar un equipo nuevo

`plugins.yaml` lista lo que quiero en todos mis equipos, en tres secciones:

- `marketplaces:` plugins de terceros (gstack, ECC, pixelfx, hyperframes, ffmpeg-skill…). `sparse:` baja solo algunas carpetas de repos enormes.
- `skills:` skills que se clonan en `~/.claude/skills/` (cinecode, ghost-editor, claude-shorts).
- `projects:` proyectos completos que se clonan en `~/claude-projects/` y se usan abriendo Claude Code dentro (OpenMontage, AI Job Search) o se dejan corriendo como app (Paperclip).
- `tools:` programas de sistema que usan varias skills (yt-dlp, Whisper). El setup solo revisa si están y, si faltan, muestra cómo instalarlos.

Cada entrada tiene un comentario que explica qué hace. `post_install:` guarda el comando de dependencias que el setup muestra como pendiente la primera vez (no lo ejecuta solo). Con Claude Code y git instalados, un comando deja el equipo listo, y volver a correrlo actualiza todo:

```bash
# Linux / macOS
curl -fsSL https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.sh | bash
```

```powershell
# Windows (PowerShell)
irm https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.ps1 | iex
```

Desde el repo clonado: `bash scripts/setup.sh` o `powershell -ExecutionPolicy Bypass -File scripts\setup.ps1`.

`setup.sh` **instala lo que falta y actualiza lo que ya está**. Para instalar solo una entrada nueva, sin recorrer todo:

```bash
bash scripts/setup.sh --solo marketingskills      # parte del repo o del nombre
bash scripts/setup.sh --solo find-skills          # skill de external/ o skills/: actualiza solo el marketplace propio
```

En Windows: `powershell -ExecutionPolicy Bypass -File scripts\setup.ps1 -Solo marketingskills`.
Para agregar algo de terceros, suma su repo a `plugins.yaml` (en `marketplaces:` si trae `.claude-plugin/marketplace.json`, en `skills:` si es un `SKILL.md` en la raíz, en `projects:` si es un proyecto que se abre con Claude Code) y haz push; en cada equipo, vuelve a correr el setup.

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

## Agregar skills de otros repositorios de GitHub

Pega el link en `external-skills.yaml`:

```yaml
skills:
  - url: https://github.com/anthropics/skills/tree/main/skills/skill-creator   # una skill
    category: core
  - url: https://github.com/dueño/repo                                         # todas las del repo
    category: dev
    include: [solo-esta, y-esta]                                               # opcional
```

Y ejecuta:

```bash
python3 scripts/sync_external.py      # copia las skills a external/<nombre>/
python3 scripts/build_marketplace.py  # las agrega a los plugins
git add -A && git commit -m "feat(external): agrega ..." && git push
```

Desde ahí funcionan igual que las propias: en el plugin, con `install.sh` y en los zips de `package.sh`.

- `external-skills.lock.json` guarda el commit exacto de cada skill, así que correr el script de nuevo no cambia nada.
- `python3 scripts/sync_external.py --update` trae la última versión. Un workflow lo hace cada lunes y abre un PR con los cambios.
- Si quitas un link del YAML, la skill se borra de `external/` en la próxima sincronización.
- Revisa la licencia de cada repo: el script copia su `LICENSE` junto a la skill y avisa si no encuentra ninguno.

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
skills/<nombre>/SKILL.md          # skills propias (+ references/, scripts/, assets/)
external-skills.yaml              # links de GitHub a skills de terceros
external-skills.lock.json         # commit fijado de cada skill externa
external/<nombre>/                # generado: copias de las skills externas
templates/SKILL.template.md
plugins.yaml                      # marketplaces/plugins a instalar en cada equipo
scripts/  setup.sh · setup.ps1 · validate.py · build_marketplace.py · sync_external.py · install.sh · package.sh
.github/workflows/ci.yml          # valida, comprueba el marketplace y empaqueta
.github/workflows/update-external.yml  # PR semanal con actualizaciones de las externas
```
