# Instala o actualiza en este equipo los plugins y skills de Claude Code listados en plugins.yaml.
#
#   powershell -ExecutionPolicy Bypass -File scripts\setup.ps1          # desde el repo clonado
#   irm https://raw.githubusercontent.com/lnavarroa/claude-skills-collection/main/scripts/setup.ps1 | iex
#
# Opciones (solo al correrlo como archivo):
#   -File RUTA|URL   usar otro plugins.yaml
#   -NoUpdate        solo agregar e instalar lo que falte, sin actualizar lo existente
#
# Se puede correr las veces que quieras: lo que ya esta instalado se actualiza.
# Compatible con Windows PowerShell 5.1 y PowerShell 7.

param(
    [string]$File = "",
    [switch]$NoUpdate
)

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
$skills = New-Object System.Collections.ArrayList    # seccion skills
$section = ""
$current = $null
$inList = $false
foreach ($raw in ($yaml -split "`r?`n")) {
    $line = $raw -replace '\s+#.*$', ''
    if ($line -match '^\s*(#|$)') { continue }
    if ($line -match '^([^\s-][^:]*):') { $section = $Matches[1].Trim(); $current = $null; $inList = $false; continue }
    if ($line -match '^\s*(-\s+)?repo:\s*(.+)$') {
        $repo = Clean $Matches[2]
        $repo = $repo -replace '^https?://github\.com/', '' -replace '\.git$', '' -replace '/$', ''
        $current = @{ Repo = $repo; Name = ($repo -split '/')[-1]; Plugins = New-Object System.Collections.ArrayList }
        if ($section -eq "skills") { [void]$skills.Add($current) } else { [void]$entries.Add($current) }
        $inList = $false
        continue
    }
    if ($line -match '^\s*name:\s*(.+)$') {
        if ($current) { $current.Name = Clean $Matches[1] }
        continue
    }
    if ($line -match '^\s*plugins:\s*(.*)$') {
        $rest = $Matches[1].Trim()
        if ($rest.StartsWith('[')) {
            foreach ($p in ($rest.Trim('[', ']') -split ',')) { $p = Clean $p; if ($p -and $current) { [void]$current.Plugins.Add($p) } }
            $inList = $false
        } else { $inList = $true }
        continue
    }
    if ($inList -and $line -match '^\s*-\s*(\S.*)$') {
        if ($current) { [void]$current.Plugins.Add((Clean $Matches[1])) }
        continue
    }
    $inList = $false
}
if (($entries.Count + $skills.Count) -eq 0) { Fail "No encontre marketplaces ni skills en $File" }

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
    Write-Host "-> Marketplace $($e.Repo)"
    $r = Invoke-Claude @("plugin", "marketplace", "add", $e.Repo)
    if ($r.Code -ne 0) {
        Write-Host "   [X] no se pudo agregar:" -ForegroundColor Red
        Write-Host (($r.Out -split "`n" | Select-Object -Last 5) -join "`n")
        $fails++
    }
}

if (-not $NoUpdate) {
    Write-Host "-> Actualizando catalogos"
    $r = Invoke-Claude @("plugin", "marketplace", "update")
    if ($r.Code -ne 0) { Write-Host "   [!] alguna actualizacion fallo; sigo con lo que hay" -ForegroundColor Yellow }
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

# 5. Skills que se instalan con git clone en ~/.claude/skills/<nombre>.
$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
$skillsDir = Join-Path $configDir "skills"
foreach ($sk in $skills) {
    $dest = Join-Path $skillsDir $sk.Name
    Write-Host "-> Skill $($sk.Repo) -> $dest"
    if (Test-Path (Join-Path $dest ".git")) {
        if ($NoUpdate) { Write-Host "   [=] $($sk.Name) (ya instalada)"; continue }
        $out = & git -C $dest pull --ff-only -q 2>&1 | ForEach-Object { "$_" }
        if ($LASTEXITCODE -eq 0) { Write-Host "   [ok] $($sk.Name) (al dia)" -ForegroundColor Green }
        else { Write-Host "   [X] $($sk.Name): git pull fallo (cambios locales?)" -ForegroundColor Red; Write-Host ($out -join "`n"); $fails++ }
    } elseif (Test-Path $dest) {
        Write-Host "   [!] $dest ya existe y no es un clon de git; lo dejo como esta" -ForegroundColor Yellow
    } else {
        New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null
        $out = & git clone -q --depth 1 "https://github.com/$($sk.Repo).git" $dest 2>&1 | ForEach-Object { "$_" }
        if ($LASTEXITCODE -eq 0) { Write-Host "   [+] $($sk.Name)" -ForegroundColor Green }
        else { Write-Host "   [X] $($sk.Name): no se pudo clonar" -ForegroundColor Red; Write-Host ($out -join "`n"); $fails++ }
    }
}

Write-Host ""
if ($fails -eq 0) {
    Write-Host "Listo. Abre una sesion nueva de Claude Code para usar los plugins y skills." -ForegroundColor Green
} else {
    Write-Host "Termino con $fails error(es)." -ForegroundColor Yellow
}
# Con `irm | iex`, exit cerraria la ventana de PowerShell; solo salimos con codigo si corre como archivo.
if ($PSCommandPath) { exit ([int]($fails -gt 0)) }
