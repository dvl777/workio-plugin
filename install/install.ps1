# Installs the Workio plugin for the AI clients found on this computer.
#
#   irm https://raw.githubusercontent.com/<repository>/main/install/install.ps1 | iex
#
# Safe to run again: every step checks what is already there.
# The two lines below are written by scripts/configure.mjs - do not edit them by hand.

$Repository = 'example/workio-plugin'
$PluginName = 'workio'

$ErrorActionPreference = 'Stop'
$PluginId = "$PluginName@$PluginName"
$done = @()
$next = @()

function Write-Step([string]$Text) { Write-Host "-> $Text" -ForegroundColor Cyan }

function Set-JsonProperty($Object, [string]$Name, $Value) {
    if ($Object.PSObject.Properties[$Name]) { $Object.$Name = $Value }
    else { $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value }
}

# --- Claude Code / Claude Desktop -------------------------------------------
# Registering the marketplace in the user settings with autoUpdate is what
# keeps the plugin current: third-party marketplaces do not auto-update by
# default. Claude Desktop's Code tab reads the same settings file.
Write-Step 'Claude: registering the plugin marketplace with automatic updates'

$claudeDir = if ($env:WORKIO_CLAUDE_DIR) { $env:WORKIO_CLAUDE_DIR } else { Join-Path $HOME '.claude' }
$settingsPath = Join-Path $claudeDir 'settings.json'
New-Item -ItemType Directory -Force $claudeDir | Out-Null

$settings = [pscustomobject]@{}
if (Test-Path $settingsPath) {
    $raw = Get-Content $settingsPath -Raw
    if ($raw.Trim()) {
        try { $settings = $raw | ConvertFrom-Json }
        catch { throw "Could not read $settingsPath (invalid JSON). Fix or remove it, then run this again." }
    }
    Copy-Item $settingsPath "$settingsPath.bak" -Force
}

if (-not $settings.PSObject.Properties['extraKnownMarketplaces']) { Set-JsonProperty $settings 'extraKnownMarketplaces' ([pscustomobject]@{}) }
Set-JsonProperty $settings.extraKnownMarketplaces $PluginName ([pscustomobject]@{
    source     = [pscustomobject]@{ source = 'github'; repo = $Repository }
    autoUpdate = $true
})

if (-not $settings.PSObject.Properties['enabledPlugins']) { Set-JsonProperty $settings 'enabledPlugins' ([pscustomobject]@{}) }
Set-JsonProperty $settings.enabledPlugins $PluginId $true

# UTF-8 without BOM, which Windows PowerShell 5.1's Set-Content cannot write.
[System.IO.File]::WriteAllText($settingsPath, ($settings | ConvertTo-Json -Depth 20), (New-Object System.Text.UTF8Encoding $false))
$done += "Claude settings updated ($settingsPath)"

if (Get-Command claude -ErrorAction SilentlyContinue) {
    Write-Step 'Claude Code: installing the plugin'
    & claude plugin marketplace add $Repository 2>&1 | Out-Null
    & claude plugin install $PluginId --scope user 2>&1 | Out-Null
    $done += 'Claude Code plugin installed'
} else {
    $next += 'Claude Desktop: open the Code tab, choose + > Add plugins, and install "' + $PluginName + '" (it is already listed).'
}
$next += 'Claude: run /mcp, choose "' + $PluginName + '" and "Authenticate" (once).'

# --- Codex ------------------------------------------------------------------
if (Get-Command codex -ErrorAction SilentlyContinue) {
    Write-Step 'Codex: adding the plugin marketplace'
    & codex plugin marketplace add $Repository 2>&1 | Out-Null
    $done += 'Codex marketplace added'
    $next += 'Codex: open /plugins, install "' + $PluginName + '", then start a new session.'
}

# --- Gemini CLI ---------------------------------------------------------------
if (Get-Command gemini -ErrorAction SilentlyContinue) {
    Write-Step 'Gemini CLI: installing the extension with automatic updates'
    & gemini extensions install "https://github.com/$Repository" --auto-update --consent 2>&1 | Out-Null
    $done += 'Gemini CLI extension installed'
    $next += 'Gemini CLI: run /mcp auth ' + $PluginName + ' (once).'
}

Write-Host ''
Write-Host 'Done:' -ForegroundColor Green
$done | ForEach-Object { Write-Host "  - $_" }
Write-Host 'Next:' -ForegroundColor Yellow
$next | ForEach-Object { Write-Host "  - $_" }
