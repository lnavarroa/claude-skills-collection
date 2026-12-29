# Catálogo de la colección

Todo lo que está en la colección, ordenado por tema. Dentro de cada tema se separa por **tipo**, que es lo que define cómo se instala:

| Tipo | Dónde está definido | Cómo queda instalado |
|---|---|---|
| **Plugin (marketplace)** | `plugins.yaml` → `marketplaces:` | `claude plugin install`; se activa solo en Claude Code |
| **Skill externa** | `external-skills.yaml` → copiada en `external/` | Va dentro de mi marketplace propio (`lnavarroa-skills`) |
| **Skill clonada** | `plugins.yaml` → `skills:` | Repo clonado en `~/.claude/skills/` |
| **Proyecto** | `plugins.yaml` → `projects:` | Repo clonado en `~/claude-projects/`; se usa abriendo `claude` dentro |
| **Herramienta** | `plugins.yaml` → `tools:` | Programa del sistema; el setup solo revisa si está |
| **Skill propia** | `skills/` | Escrita por mí; va en mi marketplace propio |

Instalar una sola entrada: `bash scripts/setup.sh --solo <nombre>`.
Cada entrada de los YAML tiene su descripción, requisitos, **Vender como servicio (TokensLab)** y **A quién ofrecerlo**.

---

## #Video

### Crear videos (con código o IA)
- **Plugin (marketplace)**
  - `hyperframes` (HeyGen): videos hechos como HTML y renderizados a MP4.
  - `remotion` (oficial): videos programáticos con React.
  - `motion-video` (bestagentkits): motion graphics sincronizados con la música.
  - `lemo-opuscar`: cortometrajes 100 % con código.
  - `explainer-video` (doorlessai): 132 estilos de explainer 3D en código.
  - `cinematic-skill`: documentales narrados con mapas, fotos y cifras.
  - `higgsfield` (oficial): imagen y video con IA + Virality Predictor.
- **Skill clonada**
  - `cinecode`: cortos, comerciales y videoclips en código.
  - `video-shotcraft`: motion design para videos de producto.
  - `cartoon-3d-short` (claude-animated-shorts): shorts animados 2D en mundo 3D.
- **Proyecto**
  - `OpenMontage`: estudio de producción de video con agentes.
  - `Agent Video Toolkit` (Digital Samba): guion, voz, música y render con modelos abiertos.
  - `Stickman Video Director`: videos de monitos de palitos (Director / Autopilot).
  - `Open Generative AI`: estudio de imagen y video con 600+ modelos (MuAPI).
  - `Audio2Face-3D SDK` (NVIDIA): cara 3D animada desde audio.
- **Skill externa**
  - `cap-demo` (Cap): video demo 3D de cualquier URL.

### Editar y recortar
- **Plugin (marketplace)**
  - `ffmpeg-skill`: edición de video y audio sin escribir comandos.
  - `autoclip`: clips verticales desde videos largos.
- **Skill clonada**
  - `video-use` (Browser Use): editor conversacional; tomas crudas → `final.mp4`.
  - `ghost-editor`: reels desde videos grabados con el celular.
  - `shorts` (claude-shorts): de video largo a clips con subtítulos animados.

### Ver y analizar videos
- **Plugin (marketplace)**
  - `watch` (claude-video): Claude "ve" videos (frames + transcripción; modo Gemini).
  - `claude-video-vision`: lo mismo vía MCP, mejor análisis de audio.
- **Skill clonada**
  - `video-analyzer` (Claude Vision): Gemini analiza un video local.
- **Skill externa**
  - `video-lens`: resumen HTML de un video de YouTube.
  - `youtube-downloader` (Composio): descarga videos de YouTube.

### Grabar pantalla
- **Herramienta**
  - `Cap`: alternativa abierta a Loom.
- **Skill externa**
  - `cap`: Claude maneja grabaciones de Cap por CLI/MCP.

### Herramientas de apoyo
- **Herramienta**
  - `yt-dlp`: descarga video y audio.
  - `whisper` / `faster-whisper`: transcripción local.

---

## #Animación y Motion Graphics

- **Plugin (marketplace)**
  - `motion-skills` (iart-ai): infografías, gráficos animados, zócalos, b-roll (+20 packs opcionales, p. ej. mapas animados).
  - `gsap-skills` (GreenSock, oficial): animación web con GSAP y ScrollTrigger.
  - `pixelfx`: efectos y animaciones pixel art.
- **Skill externa**
  - Motion Graphics Skill Pack (Charlie Hills, 15 skills): `animated-chart`, `apple-launch-film`, `brand-intake`, `launch-video`, `loop-cover`, `milestone-reveal`, `model-showdown`, `motion-brief-writer`, `motion-effects`, `motion-prompt-writer`, `newsletter-promo`, `reel-export`, `reference-to-motion`, `title-sequence-3d`, `vox-explainer`.

---

## #Audio, Voz y Música

- **Plugin (marketplace)**
  - `earshot`: crea y "escucha" sonidos (catálogo de 922) + `real-sound` (sonido real con licencia para videos).
- **Skill externa**
  - `openverse-sfx`: música y efectos con licencia desde Openverse, masterizado.
  - `voicestudio`: maneja la app VoiceStudio desde Claude.
- **Proyecto**
  - `ACE-Step 1.5`: genera música completa en local (trae sus skills).
- **Herramienta**
  - `VoiceStudio`: estudio de voz con IA local.
  - `OpenWhispr`: dictado por voz y actas de reuniones.
  - `earshot` (CLI/MCP): motor de las skills de earshot.
  - `whisper` / `faster-whisper`: transcripción.

---

## #Redes Sociales y YouTube

### Investigar el nicho ("espía de nicho")
- **Plugin (marketplace)**
  - `last30days`: qué se habla de un tema en 30 días (Reddit, X, YouTube, TikTok...).
  - `agent-reach`: leer YouTube, Reddit, X, GitHub y podcasts.
- **Skill externa**
  - youtube-data-skills: `youtube-trending-scanner`, `youtube-competitor-analyzer`, `youtube-topic-researcher`, `youtube-comment-miner`, `youtube-title-tag-optimizer`, `youtube-thumbnail-analyzer`, `youtube-channel-breakdown`, `youtube-content-strategist`.
- **Skill propia**
  - `buscar-nichos`: compara nichos de YouTube con vistas reales (yt-dlp).
- **Herramienta**
  - `Agent Reach` (CLI).

### Estrategia y contenido
- **Plugin (marketplace)**
  - `youtube-strategy`: flujo completo de contenido para YouTube.
- **Skill externa**
  - `content-research-writer` (Composio): contenido investigado con fuentes.

### Publicar
- **Skill clonada**
  - `upload-post`: publica y programa en TikTok, Instagram, YouTube, LinkedIn, X y más.

---

## #Marketing y SEO

- **Plugin (marketplace)**
  - `marketing-skills` (Corey Haines, 53 skills): CRO, copy, `seo-audit`, `ai-seo`, `pricing`, `content-strategy`, anuncios, lanzamientos.
  - `firecrawl` (oficial): scraping web.
  - `posthog` (oficial): analítica de producto.
- **Skill externa**
  - `competitive-ads-extractor` (Composio): anuncios de la competencia.
  - `domain-name-brainstormer` (Composio): ideas de dominio.

---

## #Diseño Web y UI

- **Plugin (marketplace)**
  - `taste-skill`: buen gusto de diseño web.
  - `uizze` (anti-ui-slop): evita interfaces "genéricas de IA".
  - `impeccable`: crítica, auditoría y pulido de diseño.
  - `example-skills` (Anthropic): `frontend-design`, `canvas-design`, `theme-factory`, `brand-guidelines`...
  - `gsap-skills`: ver #Animación.
- **Skill externa**
  - `web-design-guidelines` (Vercel): revisión de UI y accesibilidad.

---

## #Juegos

### General / navegador / 3D
- **Plugin (marketplace)**
  - `mcp-for-blender`: Claude arma escenas 3D en Blender.
  - `unreal-engine-skills-for-claude-code` (Epic, oficial): control del editor de Unreal.
  - `spritecook`: sprites, tilesets, UI y animaciones (`animate_game_art`).
  - `pixelfx`: ver #Animación.
- **Skill externa**
  - `opengame`: juegos de navegador.
  - `sprite-stacking`: pixel art "falso 3D" giratorio.
- **Proyecto**
  - `Claude Code Game Studios`: estudio de videojuegos con 49 agentes.
  - `Audio2Face-3D SDK`: ver #Video.

### Roblox
- **Plugin (marketplace)**
  - `roblox` (roblox-dev-kit): setup, doctor, find-resources, Blender → Roblox.
- **Proyecto**
  - `roblox-brain`: 23 skills (instalar por juego).
  - `roblox-project-template`: plantilla base ("Game Boilerplate").
  - `ProfileStore`: datos de jugadores (referencia; se instala con Wally).
  - `Fusion`: UI reactiva (referencia; se instala con Wally).
- **Herramienta**
  - `Roblox Studio MCP`
  - `Rokit`
  - `Rojo`
  - `Wally`
  - `selene`
  - `StyLua`
  - `luau-lsp`
  - `Blink`

---

## #E-commerce y Ventas

- **Plugin (marketplace)**
  - `first-customer-finder`: primeros clientes para una startup.
- **Skill externa**
  - Nexscope:
    - `dropshipping-product-research`
    - `shopify-dropshipping`
    - `product-description-generator`
    - `product-title-optimization`
    - `competitor-price-analysis`
    - `product-review-analysis`
    - `ecommerce-landing-page`
    - `tiktok-shop-trending-products`
    - `multichannel-ecommerce`
    - `profit-margin-calculator-shopify`
  - `lead-research-assistant` (Composio): prospección B2B.
- **Proyecto**
  - `eCommerce-Skills` (Nexscope): catálogo de 162 skills.
  - `open-yc-playbook`: playbook de YC para los primeros 100 clientes.

---

## #Negocio y Emprendimiento

- **Plugin (marketplace)**
  - `founder-skill`: validar un negocio antes de lanzar.
- **Proyecto**
  - `open-yc-playbook`: ver #E-commerce.

---

## #Programación y Calidad de Código

- **Plugin (marketplace)**
  - `superpowers` (oficial): brainstorming, planes, TDD, debugging, revisiones.
  - `ponytail`: el cambio más chico que resuelve la tarea.
  - `codex` (OpenAI): `/codex:review`, `/codex:adversarial-review`, `/codex:rescue`.
  - `gstack` (Garry Tan): flujo de ingeniería completo.
  - `ecc`: sistema de ingeniería completo.
  - `mattpocock-skills`: 27 skills de ingeniería.
  - `claude-api` (Anthropic): programar apps con Claude.
  - `playwright` (oficial): pruebas automáticas de sitios.
- **Herramienta**
  - `OpenHands` (agent-canvas): agente de desarrollo.
  - `claude-code-templates`: catálogo de agentes, comandos, hooks y MCP.

---

## #Agentes y Automatización

- **Plugin (marketplace)**
  - `agent-browser`: navegador para agentes.
  - `cli-anything`: convierte programas con interfaz gráfica en CLIs para agentes.
  - `composio`: un conector para 1.000+ apps.
- **Skill externa**
  - `browser-use`: navegar y llenar formularios.
  - `cli-hub-meta-skill`: catálogo de ~70 CLIs listas.
- **Proyecto**
  - `Paperclip`: "empresa" de agentes.
  - `FreeLLMAPI`: planes gratis de IA en un endpoint.
- **Herramienta**
  - `browser-use`
  - `agent-browser` (CLI)
  - `Hermes Agent`
  - `TradingAgents`: investigación financiera con agentes.

---

## #Investigación y Documentos

- **Plugin (marketplace)**
  - `perplexity`: búsqueda con fuentes y deep research.
  - `document-skills` (Anthropic): Excel, Word, PowerPoint y PDF.
- **Skill externa**
  - `docling`: entender documentos y prepararlos para RAG.
  - `meeting-insights-analyzer` (Composio): análisis de reuniones.
  - `invoice-organizer` (Composio): ordenar facturas y boletas.
  - `openwhispr-cli`: notas y transcripciones de OpenWhispr.
- **Herramienta**
  - `MarkItDown`: documentos a Markdown (ahorra tokens).
  - `docling`

---

## #Empleo

- **Plugin (marketplace)**
  - `career-ops`: búsqueda de trabajo completa.
- **Skill externa**
  - `tailored-resume-generator` (Composio): CV adaptado por oferta.
- **Proyecto**
  - `AI Job Search`: postulaciones con CV, carta y entrevista.

---

## #Apps Autoalojadas (para clientes)

- **Proyecto**
  - `Chatwoot`: atención al cliente omnicanal (WhatsApp, Instagram, web).
  - `OpenProject`: gestión de proyectos.
  - `Cal.diy`: agenda y reservas.
- **Skill externa**
  - `calcom-api`: API de reservas de Cal.diy.
- **Herramienta**
  - `AppFlowy`: alternativa a Notion.

---

## #Claude y la Colección (herramientas internas)

- **Plugin (marketplace)**
  - `claude-skills-collection`: mi marketplace propio, con todas las skills externas y propias.
  - `claude-mem`: memoria entre sesiones.
  - `example-skills` → `skill-creator` (Anthropic).
- **Skill propia**
  - `crear-skill`: crear o mejorar skills de esta colección.
- **Skill externa**
  - `skill-creator`
  - `find-skills`: buscar skills en skills.sh.
  - `skill-inspector` (NVIDIA): revisar si una skill es segura.
- **Herramienta**
  - `skills` CLI
  - `SkillSpector`
