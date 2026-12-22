# Instala o actualiza en este equipo los plugins y skills de Claude Code listados en plugins.yaml.
#
#   powershell -ExecutionPolicy Bypass -File scripts\setup.ps1          # desde el repo clonado
#   irm https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.ps1 | iex
#
# Opciones (solo al correrlo como archivo):
#   -File RUTA|URL   usar otro plugins.yaml
#   -NoUpdate        solo agregar e instalar lo que falte, sin actualizar lo existente
#   -Solo NOMBRE     instalar o actualizar SOLO lo que coincida con NOMBRE (parte del repo o del nombre),
#                    p. ej. -Solo marketingskills. Si es una skill de la coleccion (external/ o skills/),
#                    actualiza solo el marketplace propio. Mucho mas rapido.
#
# Se puede correr las veces que quieras: lo que ya esta instalado se actualiza.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

param(
    [string]$File = "",
    [switch]$NoUpdate,
    [string]$Solo = ""
)
$OwnRepo = "lnavarroa/claude-skills-collection"

$ErrorActionPreference = "Continue"
$DefaultUrl = "https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/plugins.yaml"
if (-not $env:CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS) { $env:CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS = "600000" }  # repos grandes
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

function Fail([string]$msg) {
    Write-Host "[X] $msg" -ForegroundColor Red
    if ($PSCommandPath) { exit 1 } else { throw $msg }   # con `irm | iex`, exit cerraria la ventana
}

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Fail "No encuentro 'claude'. Instala Claude Code: irm https://claude.ai/install.ps1 | iex"
}
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "Falta git. Instala Git for Windows: winget install --id Git.Git -e"
}

# Ejecuta claude y devuelve @{ Code; Out } sin que PowerShell trate stderr como error.
function Invoke-Claude([string[]]$ClaudeArgs) {
    $out = & claude @ClaudeArgs 2>&1 | ForEach-Object { "$_" }
    return @{ Code = $LASTEXITCODE; Out = ($out -join "`n") }
}

# 1. Leer plugins.yaml: el del repo si el script corre desde ahi; si no, el de GitHub.
if (-not $File) {
    $local = if ($PSScriptRoot) { Join-Path (Split-Path $PSScriptRoot -Parent) "plugins.yaml" } else { "" }
    if ($local -and (Test-Path $local)) { $File = $local } else { $File = $DefaultUrl }
}
if ($File -match '^https?://') {
    try { $yaml = (Invoke-WebRequest -UseBasicParsing -Uri $File).Content } catch { Fail "No pude descargar $File" }
    if ($yaml -is [byte[]]) { $yaml = [System.Text.Encoding]::UTF8.GetString($yaml) }
} else {
    $yaml = Get-Content -Raw -Encoding UTF8 $File
}
Write-Host "Usando $File"

# 2. Parsear el YAML (formato simple: "- repo: x" + "plugins: [a, b]" o lista con guiones).
function Clean([string]$s) { return $s.Trim().Trim('"', "'").Trim() }
$entries = New-Object System.Collections.ArrayList   # seccion marketplaces
$skills = New-Object System.Collections.ArrayList    # secciones skills y projects (se clonan con git)
$tools = New-Object System.Collections.ArrayList     # seccion tools (solo se revisa si estan)
$section = ""
$current = $null
$inList = ""
foreach ($raw in ($yaml -split "`r?`n")) {
    $line = $raw -replace '\s+#.*$', ''
    if ($line -match '^\s*(#|$)') { continue }
    if ($line -match '^([^\s-][^:]*):') { $section = $Matches[1].Trim(); $current = $null; $inList = ""; continue }
    if ($line -match '^\s*(-\s+)?repo:\s*(.+)$') {
        $repo = Clean $Matches[2]
        $repo = $repo -replace '^https?://github\.com/', '' -replace '\.git$', '' -replace '/$', ''
        $current = @{ Repo = $repo; Name = ($repo -split '/')[-1]; Kind = $section; Path = ""; Post = "";
                      Command = ""; Install = ""; InstallWindows = "";
                      Plugins = New-Object System.Collections.ArrayList; Sparse = New-Object System.Collections.ArrayList }
        if ($section -eq "skills" -or $section -eq "projects") { [void]$skills.Add($current) }
        elseif ($section -eq "tools") { [void]$tools.Add($current) }
        else { [void]$entries.Add($current) }
        $inList = ""
        continue
    }
    if ($line -match '^\s*(name|path|post_install|command|install|install_windows):\s*(.+)$') {
        if ($current) {
            $v = Clean $Matches[2]
            switch ($Matches[1]) {
                "name" { $current.Name = $v } "path" { $current.Path = $v } "post_install" { $current.Post = $v }
                "command" { $current.Command = $v } "install" { $current.Install = $v } "install_windows" { $current.InstallWindows = $v }
            }
        }
        $inList = ""
        continue
    }
    if ($line -match '^\s*(plugins|sparse):\s*(.*)$') {
        $key = if ($Matches[1] -eq "plugins") { "Plugins" } else { "Sparse" }
        $rest = $Matches[2].Trim()
        if ($rest.StartsWith('[')) {
            foreach ($p in ($rest.Trim('[', ']') -split ',')) { $p = Clean $p; if ($p -and $current) { [void]$current[$key].Add($p) } }
            $inList = ""
        } elseif ($rest) { if ($current) { [void]$current[$key].Add((Clean $rest)) }; $inList = "" }
        else { $inList = $key }
        continue
    }
    if ($inList -and $line -match '^\s*-\s*(\S.*)$') {
        if ($current) { [void]$current[$inList].Add((Clean $Matches[1])) }
        continue
    }
    $inList = ""
}
if (($entries.Count + $skills.Count + $tools.Count) -eq 0) { Fail "No encontre marketplaces ni skills en $File" }

# -Solo: quedarse solo con lo que coincide; si es una skill de la coleccion propia, sumar el marketplace propio.
if ($Solo) {
    $pat = ($Solo.ToLower() -replace '^https://github\.com/', '' -replace '\.git$', '' -replace '/$', '')
    function Match-Solo($x) { return ($x.Repo.ToLower().Contains($pat) -or $x.Name.ToLower().Contains($pat)) }
    $ownEntry = $entries | Where-Object { $_.Repo.ToLower() -eq $OwnRepo } | Select-Object -First 1
    $entries = @($entries | Where-Object { Match-Solo $_ })
    $skills = @($skills | Where-Object { Match-Solo $_ })
    $tools = @($tools | Where-Object { Match-Solo $_ })
    $root = if ($File -notmatch '^https?://') { Split-Path (Resolve-Path $File) -Parent } else { "" }
    $inCollection = $false
    if ($root) {
        if ((Test-Path (Join-Path $root "external\$Solo")) -or (Test-Path (Join-Path $root "skills\$Solo"))) { $inCollection = $true }
        $ext = Join-Path $root "external-skills.yaml"
        if ((Test-Path $ext) -and (Get-Content $ext | Where-Object { $_ -notmatch '^\s*#' -and $_.ToLower().Contains($pat) })) { $inCollection = $true }
    }
    if ($inCollection -and $ownEntry -and -not ($entries | Where-Object { $_.Repo.ToLower() -eq $OwnRepo })) {
        Write-Host "-> $Solo es una skill de tu coleccion: actualizo el marketplace propio"
        $entries = @($entries) + $ownEntry
    }
    if (($entries.Count + $skills.Count + $tools.Count) -eq 0) { Fail "No encontre '$Solo' en plugins.yaml ni en la coleccion" }
}

function Get-MarketplaceName([string]$repo) {
    $r = Invoke-Claude @("plugin", "marketplace", "list", "--json")
    try { $list = $r.Out | ConvertFrom-Json } catch { return $null }
    foreach ($m in $list) {
        $src = "$($m.repo)$($m.url)".ToLower() -replace '\.git$', ''
        if ($src -eq $repo.ToLower() -or $src.EndsWith("/" + $repo.ToLower())) { return $m.name }
    }
    return $null
}

$fails = 0
# 3. Agregar marketplaces (si ya existen, no pasa nada).
foreach ($e in $entries) {
    $addArgs = @("plugin", "marketplace", "add", $e.Repo)
    if ($e.Sparse.Count -gt 0) {
        Write-Host "-> Marketplace $($e.Repo) (solo: $($e.Sparse -join ' '))"
        $addArgs += "--sparse"; $addArgs += @($e.Sparse)
    } else { Write-Host "-> Marketplace $($e.Repo)" }
    $r = Invoke-Claude $addArgs
    if ($r.Code -ne 0) {
        Write-Host "   [X] no se pudo agregar:" -ForegroundColor Red
        Write-Host (($r.Out -split "`n" | Select-Object -Last 5) -join "`n")
        $fails++
    }
}

if (-not $NoUpdate) {
    if ($Solo) {
        foreach ($e in $entries) {
            $n = Get-MarketplaceName $e.Repo
            if ($n) {
                Write-Host "-> Actualizando catalogo $n"
                if ((Invoke-Claude @("plugin", "marketplace", "update", $n)).Code -ne 0) { Write-Host "   [!] no se pudo actualizar $n" -ForegroundColor Yellow }
            }
        }
    } else {
        Write-Host "-> Actualizando catalogos"
        $r = Invoke-Claude @("plugin", "marketplace", "update")
        if ($r.Code -ne 0) { Write-Host "   [!] alguna actualizacion fallo; sigo con lo que hay" -ForegroundColor Yellow }
    }
}

# 4. Instalar (o actualizar) cada plugin.
foreach ($e in $entries) {
    $name = Get-MarketplaceName $e.Repo
    if (-not $name) { Write-Host "   [X] $($e.Repo) no quedo registrado; salto sus plugins" -ForegroundColor Red; $fails++; continue }
    foreach ($p in $e.Plugins) {
        $id = "$p@$name"
        $r = Invoke-Claude @("plugin", "install", $id)
        if ($r.Code -ne 0) {
            Write-Host "   [X] ${id}:" -ForegroundColor Red
            Write-Host (($r.Out -split "`n" | Select-Object -Last 3) -join "`n")
            $fails++
        } elseif ($r.Out -match 'already installed') {
            if (-not $NoUpdate -and (Invoke-Claude @("plugin", "update", $id)).Code -eq 0) {
                Write-Host "   [ok] $id (al dia)" -ForegroundColor Green
            } else {
                Write-Host "   [=] $id (ya instalado)"
            }
        } else {
            Write-Host "   [+] $id" -ForegroundColor Green
        }
    }
}

# 5. Repos que se instalan con git clone:
#    skills   -> ~/.claude/skills/<nombre>     (Claude Code los carga como skills personales)
#    projects -> ~/claude-projects/<nombre>    (proyectos completos: abres Claude Code dentro de ellos)
$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
$skillsDir = Join-Path $configDir "skills"
$projectsDir = if ($env:CLAUDE_PROJECTS_DIR) { $env:CLAUDE_PROJECTS_DIR } else { Join-Path $HOME "claude-projects" }
$pending = New-Object System.Collections.ArrayList
foreach ($sk in $skills) {
    if ($sk.Path) { $dest = $sk.Path -replace '^~', $HOME }
    elseif ($sk.Kind -eq "skills") { $dest = Join-Path $skillsDir $sk.Name }
    else { $dest = Join-Path $projectsDir $sk.Name }
    $label = if ($sk.Kind -eq "skills") { "Skill" } else { "Proyecto" }
    Write-Host "-> $label $($sk.Repo) -> $dest"
    if (Test-Path (Join-Path $dest ".git")) {
        if ($NoUpdate) { Write-Host "   [=] $($sk.Name) (ya instalado)"; continue }
        $out = & git -C $dest pull --ff-only -q 2>&1 | ForEach-Object { "$_" }
        if ($LASTEXITCODE -eq 0) { Write-Host "   [ok] $($sk.Name) (al dia)" -ForegroundColor Green }
        else { Write-Host "   [X] $($sk.Name): git pull fallo (cambios locales?)" -ForegroundColor Red; Write-Host ($out -join "`n"); $fails++ }
    } elseif (Test-Path $dest) {
        Write-Host "   [!] $dest ya existe y no es un clon de git; lo dejo como esta" -ForegroundColor Yellow
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
        $out = & git clone -q --depth 1 "https://github.com/$($sk.Repo).git" $dest 2>&1 | ForEach-Object { "$_" }
        if ($LASTEXITCODE -eq 0) {
            Write-Host "   [+] $($sk.Name)" -ForegroundColor Green
            if ($sk.Post) { [void]$pending.Add("$($sk.Name): cd `"$dest`"; $($sk.Post)") }
        }
        else { Write-Host "   [X] $($sk.Name): no se pudo clonar" -ForegroundColor Red; Write-Host ($out -join "`n"); $fails++ }
    }
}

# 6. Herramientas de sistema (seccion tools): solo se revisa si estan; no se instalan solas.
$missing = New-Object System.Collections.ArrayList
foreach ($t in $tools) {
    $cmd = if ($t.Command) { $t.Command } else { $t.Name }
    if (Get-Command $cmd -ErrorAction SilentlyContinue) { Write-Host "-> Herramienta $($t.Name): [ok] instalada" -ForegroundColor Green }
    else {
        Write-Host "-> Herramienta $($t.Name): [X] falta" -ForegroundColor Yellow
        $how = if ($t.InstallWindows) { $t.InstallWindows } elseif ($t.Install) { $t.Install } else { "ver https://github.com/$($t.Repo)" }
        [void]$missing.Add("$($t.Name): $how")
    }
}
if ($missing.Count -gt 0) {
    Write-Host ""
    Write-Host "Herramientas que faltan en este equipo (instalalas tu):" -ForegroundColor Yellow
    foreach ($m in $missing) { Write-Host "  * $m" }
}

if ($pending.Count -gt 0) {
    Write-Host ""
    Write-Host "Pendiente (instalacion de dependencias, una vez por equipo; revisalo antes de ejecutarlo):" -ForegroundColor Yellow
    foreach ($p in $pending) { Write-Host "  * $p" }
    Write-Host "  (los comandos con bash/make necesitan WSL o Git Bash en Windows)"
}

Write-Host ""
if ($fails -eq 0) {
    Write-Host "Listo. Abre una sesion nueva de Claude Code para usar los plugins y skills." -ForegroundColor Green
} else {
    Write-Host "Termino con $fails error(es)." -ForegroundColor Yellow
}
# Con `irm | iex`, exit cerraria la ventana de PowerShell; solo salimos con codigo si corre como archivo.
if ($PSCommandPath) { exit ([int]($fails -gt 0)) }
