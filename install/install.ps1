# Connects the Workio plugin to the AI apps found on this computer: Claude
# (Desktop and Code), Codex (app and CLI), Antigravity and Gemini CLI. Shows
# what it found and lets the user choose when there is more than one.
#
#   irm https://raw.githubusercontent.com/<repository>/main/install/install.ps1 | iex
#
# Safe to run again: every step checks what is already there.
#   $env:WORKIO_LANG = 'de'                 language (en, de); default: the Windows language
#   $env:WORKIO_YES = '1'                   ask nothing, connect every app found
#   $env:WORKIO_CLIENTS = 'claude,codex'    connect exactly these (claude, codex, antigravity, gemini)
#   $env:WORKIO_CHECK = '1'                 only show which apps are there; change nothing
#
# The last line printed is WORKIO_RESULT=ok, failed or check. It reads the
# same in every language, for the AI assistant or the script that started this.
#
# This file must stay pure ASCII: Windows PowerShell 5.1 reads a script file
# without a byte order mark as ANSI, and "irm | iex" breaks on a file with
# one. German umlauts are therefore written as \u00fc escapes.
# The four lines below are written by scripts/configure.mjs - do not edit them by hand.

$Repository = 'dvl777/workio-plugin'
$PluginName = 'workio'
$ServerName = 'workio'
$ServerUrl = 'https://workio.qwe.sh/mcp'

$ErrorActionPreference = 'Stop'
$PluginId = "$PluginName@$PluginName"
$RepositoryUrl = "https://github.com/$Repository"

$Texts = @{
    en = @{
        foundTitle    = 'AI apps on this computer:'
        notFound      = 'not found'
        noneFound     = 'No AI app was found. Claude is prepared anyway: install Claude Desktop from https://claude.com/download and Workio will already be there.'
        askAll        = 'Connect Workio to all {0} apps ({1})?'
        askEachIntro  = 'OK - you will now be asked about each app separately.'
        askOne        = 'Connect Workio to {0}?'
        yesNo         = '[Y/n]'
        noneChosen    = 'No app was chosen, so nothing was changed.'
        checkOnly     = 'Check only: nothing was changed.'
        connecting    = 'Connecting {0}...'
        badJson       = 'could not read {0} (it is damaged). Repair or delete that file, then run this again.'
        claudeOk      = 'Claude: Workio is registered and updates itself'
        codexOk       = 'Codex: Workio was added to the plugin list'
        codexInstalled = 'Codex: the Workio plugin is installed'
        codexFail     = 'Codex: Workio could not be added'
        agyPlugin     = 'Antigravity: the Workio plugin is installed'
        agyServer     = 'Antigravity: the Workio server is connected'
        agyFail       = 'Antigravity: Workio could not be connected'
        geminiOk      = 'Gemini CLI: the Workio extension is installed and updates itself'
        geminiFail    = 'Gemini CLI: the Workio extension could not be installed'
        doneTitle     = 'Done:'
        failTitle     = 'Did not work:'
        nextTitle     = 'What you still need to do:'
        nextDesktop   = 'Claude Desktop: close it completely and open it again. In the Code tab type /mcp, choose "{0}" and "Authenticate" (only once).'
        nextCowork    = 'Claude Desktop, Chat and Cowork tabs (optional): Customize > Plugins > Add marketplace, and enter {0}'
        nextClaudeCli = 'Claude Code: start it again, type /mcp, choose "{0}" and "Authenticate" (only once).'
        nextGit       = 'Claude needs Git to load the plugin, and Git is missing on this computer. Run the full setup (the one that also installs the tools).'
        nextCodex     = 'Codex: open Plugins, install "{0}" and sign in when asked. Then start a new chat.'
        nextCodexSignIn = 'Codex: restart it and write in a new chat: "Sign in to Workio". A browser window opens; sign in there (only once), then start another new chat.'
        nextAgy       = 'Antigravity: restart it, then Plugins > Installed > Workio > Accounts > "Sign in". Paste the code the browser shows into Antigravity (only once).'
        nextGemini    = 'Gemini CLI: type /mcp auth {0} (only once).'
    }
    de = @{
        foundTitle    = 'KI-Apps auf diesem Computer:'
        notFound      = 'nicht gefunden'
        noneFound     = 'Es wurde keine KI-App gefunden. Claude wird trotzdem vorbereitet: Installieren Sie Claude Desktop von https://claude.com/download, dann ist Workio dort bereits vorhanden.'
        askAll        = 'Workio mit allen {0} Apps verbinden ({1})?'
        askEachIntro  = 'In Ordnung - Sie werden jetzt zu jeder App einzeln gefragt.'
        askOne        = 'Workio mit {0} verbinden?'
        yesNo         = '[J/n]'
        noneChosen    = 'Es wurde keine App ausgew\u00e4hlt, deshalb wurde nichts ge\u00e4ndert.'
        checkOnly     = 'Nur Pr\u00fcfung: Es wurde nichts ge\u00e4ndert.'
        connecting    = '{0} wird verbunden...'
        badJson       = '{0} konnte nicht gelesen werden (die Datei ist besch\u00e4digt). Reparieren oder l\u00f6schen Sie die Datei und starten Sie die Einrichtung erneut.'
        claudeOk      = 'Claude: Workio ist eingetragen und aktualisiert sich selbst'
        codexOk       = 'Codex: Workio wurde zur Plugin-Liste hinzugef\u00fcgt'
        codexInstalled = 'Codex: Das Workio-Plugin ist installiert'
        codexFail     = 'Codex: Workio konnte nicht hinzugef\u00fcgt werden'
        agyPlugin     = 'Antigravity: Das Workio-Plugin ist installiert'
        agyServer     = 'Antigravity: Der Workio-Server ist verbunden'
        agyFail       = 'Antigravity: Workio konnte nicht verbunden werden'
        geminiOk      = 'Gemini CLI: Die Workio-Erweiterung ist installiert und aktualisiert sich selbst'
        geminiFail    = 'Gemini CLI: Die Workio-Erweiterung konnte nicht installiert werden'
        doneTitle     = 'Erledigt:'
        failTitle     = 'Hat nicht funktioniert:'
        nextTitle     = 'Das m\u00fcssen Sie noch selbst tun:'
        nextDesktop   = 'Claude Desktop: Schlie\u00dfen Sie die App vollst\u00e4ndig und \u00f6ffnen Sie sie erneut. Geben Sie im Tab "Code" /mcp ein, w\u00e4hlen Sie "{0}" und "Authenticate" (nur einmal).'
        nextCowork    = 'Claude Desktop, Tabs "Chat" und "Cowork" (optional): Customize > Plugins > Add marketplace, dort {0} eingeben'
        nextClaudeCli = 'Claude Code: Starten Sie es neu, geben Sie /mcp ein, w\u00e4hlen Sie "{0}" und "Authenticate" (nur einmal).'
        nextGit       = 'Claude braucht Git, um das Plugin zu laden, und Git fehlt auf diesem Computer. F\u00fchren Sie die vollst\u00e4ndige Einrichtung aus (die auch die Werkzeuge installiert).'
        nextCodex     = 'Codex: \u00d6ffnen Sie "Plugins", installieren Sie "{0}" und melden Sie sich an, wenn Sie gefragt werden. Beginnen Sie danach einen neuen Chat.'
        nextCodexSignIn = 'Codex: Starten Sie die App neu und schreiben Sie in einem neuen Chat: "Melde mich bei Workio an". Es \u00f6ffnet sich ein Browserfenster; melden Sie sich dort an (nur einmal) und beginnen Sie danach noch einen neuen Chat.'
        nextAgy       = 'Antigravity: Starten Sie die App neu, dann Plugins > Installed > Workio > Accounts > "Sign in". F\u00fcgen Sie den Code, den der Browser anzeigt, in Antigravity ein (nur einmal).'
        nextGemini    = 'Gemini CLI: Geben Sie /mcp auth {0} ein (nur einmal).'
    }
}

$Lang = "$env:WORKIO_LANG".ToLower()
if (-not $Texts.ContainsKey($Lang)) { $Lang = (Get-UICulture).TwoLetterISOLanguageName }
if (-not $Texts.ContainsKey($Lang)) { $Lang = 'en' }

function T([string]$Key) {
    $text = [regex]::Unescape($Texts[$Lang][$Key])
    if ($args.Count) { $text -f $args } else { $text }
}

function Write-Step([string]$Text) { Write-Host "-> $Text" -ForegroundColor Cyan }

function Write-Status([string]$Mark, [string]$Color, [string]$Text) {
    Write-Host "  [$Mark] " -ForegroundColor $Color -NoNewline
    Write-Host $Text
}

# False when nobody can answer: WORKIO_YES, a redirected input, a service.
function Test-Interactive {
    if ($env:WORKIO_YES -eq '1') { return $false }
    try { return [Environment]::UserInteractive -and -not [Console]::IsInputRedirected } catch { return $false }
}

# Says how the run ended, for whoever started it: one line that reads the
# same in every language, and an exit status (0 ok or check, 1 failed).
# Pasted into a console ("irm | iex") there is no script to exit from, and
# "exit" would close the user's window; the line is then the only reliable
# signal. As a part of bootstrap.ps1 (WORKIO_NESTED) both are left to it.
function Complete-Run([string]$Status) {
    $code = @{ ok = 0; check = 0; failed = 1 }[$Status]
    $global:LASTEXITCODE = $code
    if ($env:WORKIO_NESTED -eq '1') { return }
    Write-Host ''
    Write-Host "WORKIO_RESULT=$Status"
    if ($PSCommandPath) { exit $code }
}

# Enter means yes.
function Read-Yes([string]$Question) {
    try { $reply = Read-Host "$Question $(T 'yesNo')" } catch { return $true }
    return -not ("$reply".Trim() -match '^[nN]')
}

# Runs a client's own command line and says whether it succeeded. Under
# "Stop" Windows PowerShell turns the first line a program writes to stderr
# into an exception, so the preference is relaxed for the call.
function Invoke-Quiet([string]$Command, [string[]]$Arguments) {
    $ErrorActionPreference = 'Continue'
    try {
        & $Command @Arguments 2>&1 | Out-Null
        return $LASTEXITCODE -eq 0
    } catch {
        return $false
    }
}

function Set-JsonProperty($Object, [string]$Name, $Value) {
    if ($Object.PSObject.Properties[$Name]) { $Object.$Name = $Value }
    else { $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value }
}

# Reads a JSON settings file into an object, keeping a .bak of it. Throws on
# invalid JSON: overwriting a damaged file would lose the user's settings.
function Read-JsonFile([string]$Path) {
    $object = [pscustomobject]@{}
    if (Test-Path $Path) {
        $raw = Get-Content $Path -Raw
        if ("$raw".Trim()) { $object = $raw | ConvertFrom-Json }
        Copy-Item $Path "$Path.bak" -Force
    }
    return $object
}

# UTF-8 without BOM, which Windows PowerShell 5.1's Set-Content cannot write.
function Write-TextFile([string]$Path, [string]$Content) {
    New-Item -ItemType Directory -Force (Split-Path -Parent $Path) | Out-Null
    [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding $false))
}

function Find-Command([string]$Name, [string[]]$Fallbacks) {
    $found = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { return $found.Source }
    foreach ($path in $Fallbacks) {
        if ($path -and (Test-Path $path)) { return $path }
    }
    return $null
}

# --- What is installed -----------------------------------------------------------
# Desktop apps from the Microsoft Store are not on PATH; they are found as
# packages. Listing can fail in restricted sessions, which then find none.
$packages = @()
try { $packages = @(Get-AppxPackage -ErrorAction Stop) } catch { }
function Find-Package([string]$Pattern) { $packages | Where-Object { $_.Name -match $Pattern } | Select-Object -First 1 }

$claudeCli = Find-Command 'claude' @()
$claudeDesktop = [bool](Find-Package '(^|\.)Claude$') -or (Test-Path (Join-Path $env:LOCALAPPDATA 'AnthropicClaude'))

$codexPackage = Find-Package '^OpenAI\.Codex'
# The Codex app ships its own command line, which is not on PATH.
$codexCli = Find-Command 'codex' @($(if ($codexPackage) { Join-Path $codexPackage.InstallLocation 'app\resources\codex.exe' }))

$agyCli = Find-Command 'agy' @((Join-Path $env:LOCALAPPDATA 'agy\bin\agy.exe'), (Join-Path $env:LOCALAPPDATA 'agy\bin\agy.cmd'))
$agyApp = Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Antigravity')

$geminiCli = Find-Command 'gemini' @()

$clients = @(
    @{ Key = 'claude'; Name = 'Claude'; Found = ($claudeDesktop -or [bool]$claudeCli)
       Detail = (@($(if ($claudeDesktop) { 'Claude Desktop' }), $(if ($claudeCli) { 'Claude Code' })) | Where-Object { $_ }) -join ', ' },
    @{ Key = 'codex'; Name = 'Codex'; Found = ([bool]$codexPackage -or [bool]$codexCli); Detail = 'Codex' },
    @{ Key = 'antigravity'; Name = 'Antigravity'; Found = ($agyApp -or [bool]$agyCli); Detail = 'Antigravity' },
    @{ Key = 'gemini'; Name = 'Gemini CLI'; Found = [bool]$geminiCli; Detail = 'Gemini CLI' }
)

Write-Host ''
Write-Host (T 'foundTitle')
foreach ($client in $clients) {
    if ($client.Found) { Write-Status 'ok' 'Green' $client.Detail }
    else { Write-Status '--' 'DarkGray' "$($client.Name) - $(T 'notFound')" }
}
Write-Host ''

# --- Which ones to connect -------------------------------------------------------
$found = @($clients | Where-Object { $_.Found })
$chosen = @()
$checkOnly = $env:WORKIO_CHECK -eq '1'

# No "return" below: run through "irm | iex" from bootstrap.ps1 it could end
# that script too. With nothing chosen the rest simply has nothing to do.
if ($checkOnly) {
    if ($env:WORKIO_NESTED -ne '1') { Write-Host (T 'checkOnly') }
} elseif ($env:WORKIO_CLIENTS) {
    $wanted = $env:WORKIO_CLIENTS.ToLower().Split(',') | ForEach-Object { $_.Trim() }
    $chosen = @($clients | Where-Object { $wanted -contains $_.Key })
} elseif ($found.Count -eq 0) {
    Write-Host (T 'noneFound') -ForegroundColor Yellow
    Write-Host ''
    $chosen = @($clients | Where-Object { $_.Key -eq 'claude' })
} elseif ($found.Count -eq 1 -or -not (Test-Interactive)) {
    $chosen = $found
} elseif (Read-Yes (T 'askAll' $found.Count (($found | ForEach-Object { $_.Name }) -join ', '))) {
    $chosen = $found
} else {
    Write-Host (T 'askEachIntro')
    foreach ($client in $found) {
        if (Read-Yes ('  ' + (T 'askOne' $client.Name))) { $chosen += $client }
    }
    Write-Host ''
}

if ($chosen.Count -eq 0 -and -not $checkOnly) {
    Write-Host (T 'noneChosen') -ForegroundColor Yellow
}

$done = @()
$failed = @()
$next = @()

# --- Claude Code / Claude Desktop -------------------------------------------
# Registering the marketplace in the user settings with autoUpdate is what
# keeps the plugin current: third-party marketplaces do not auto-update by
# default. Claude Desktop's Code tab reads the same settings file, and loads
# the plugin by itself at its next start.
function Connect-Claude {
    $claudeDir = if ($env:WORKIO_CLAUDE_DIR) { $env:WORKIO_CLAUDE_DIR } else { Join-Path $HOME '.claude' }
    $settingsPath = Join-Path $claudeDir 'settings.json'

    try { $settings = Read-JsonFile $settingsPath }
    catch { $script:failed += 'Claude: ' + (T 'badJson' $settingsPath); return }

    if (-not $settings.PSObject.Properties['extraKnownMarketplaces']) { Set-JsonProperty $settings 'extraKnownMarketplaces' ([pscustomobject]@{}) }
    Set-JsonProperty $settings.extraKnownMarketplaces $PluginName ([pscustomobject]@{
        source     = [pscustomobject]@{ source = 'github'; repo = $Repository }
        autoUpdate = $true
    })
    if (-not $settings.PSObject.Properties['enabledPlugins']) { Set-JsonProperty $settings 'enabledPlugins' ([pscustomobject]@{}) }
    Set-JsonProperty $settings.enabledPlugins $PluginId $true

    Write-TextFile $settingsPath ($settings | ConvertTo-Json -Depth 20)

    # Not required (the settings above are enough), but with the command line
    # the plugin is there at once instead of after the next start.
    if ($claudeCli) {
        Invoke-Quiet $claudeCli @('plugin', 'marketplace', 'add', $Repository) | Out-Null
        Invoke-Quiet $claudeCli @('plugin', 'install', $PluginId, '--scope', 'user') | Out-Null
    }

    $script:done += T 'claudeOk'
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $script:next += T 'nextGit' }
    if ($claudeDesktop -or -not $claudeCli) {
        $script:next += T 'nextDesktop' $ServerName
        $script:next += T 'nextCowork' $Repository
    }
    if ($claudeCli) { $script:next += T 'nextClaudeCli' $ServerName }
}

# --- Codex (app and CLI) --------------------------------------------------------
# Both read the same config.toml. With a command line the marketplace is
# added through it; without one the same entry is appended to the file.
function Connect-Codex {
    $codexDir = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
    $configPath = Join-Path $codexDir 'config.toml'
    $header = "[marketplaces.$PluginName]"
    $registered = { (Test-Path $configPath) -and ((Get-Content $configPath -Raw) -match ('(?m)^' + [regex]::Escape($header))) }

    if ($codexCli) { Invoke-Quiet $codexCli @('plugin', 'marketplace', 'add', $Repository) | Out-Null }

    if (-not (& $registered)) {
        try {
            $current = if (Test-Path $configPath) { Copy-Item $configPath "$configPath.bak" -Force; "$(Get-Content $configPath -Raw)".TrimEnd() + "`n`n" } else { '' }
            Write-TextFile $configPath ($current + "$header`nsource_type = `"git`"`nsource = `"$RepositoryUrl.git`"`n")
        } catch { }
    }

    if (-not (& $registered)) { $script:failed += T 'codexFail'; return }

    # The command line also installs and enables the plugin, so the user does
    # not have to find it under Plugins. The app then never offers the sign-in
    # it shows when the plugin is installed there: "codex mcp login workio"
    # does it, and the workio-update skill runs it when the user asks for it.
    $installed = { (Test-Path $configPath) -and ((Get-Content $configPath -Raw) -match ('(?m)^' + [regex]::Escape("[plugins.`"$PluginId`"]"))) }
    if ($codexCli) { Invoke-Quiet $codexCli @('plugin', 'add', $PluginId) | Out-Null }

    if (& $installed) {
        $script:done += T 'codexInstalled'
        $script:next += T 'nextCodexSignIn'
    } else {
        $script:done += T 'codexOk'
        $script:next += T 'nextCodex' $PluginName
    }
}

# --- Antigravity ------------------------------------------------------------------
# Its command line installs the whole plugin (skills and server). The app
# does not ship it, so without it the repository is cloned into the folder
# Antigravity loads plugins from; the workio-update skill pulls it later.
# Without Git the repository's archive is unpacked there instead, and a later
# run replaces it. When both fail, only the server is connected, through the
# MCP settings.

# Unpacks the repository's GitHub archive into $Destination. It is unpacked
# beside the destination first, so a failed download leaves the old copy, and
# the final rename stays on one drive.
function Save-PluginArchive([string]$Url, [string]$Destination) {
    $staging = "$Destination.download"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
        New-Item -ItemType Directory -Force $staging | Out-Null
        $zip = Join-Path $staging 'plugin.zip'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $zip -ErrorAction Stop
        Expand-Archive -Path $zip -DestinationPath $staging -Force -ErrorAction Stop
        $root = Get-ChildItem $staging -Directory | Select-Object -First 1
        if (-not $root -or -not (Test-Path (Join-Path $root.FullName 'plugin.json'))) { return $false }
        if (Test-Path $Destination) { Remove-Item -Recurse -Force $Destination }
        Move-Item $root.FullName $Destination
        return $true
    } catch {
        return $false
    } finally {
        Remove-Item -Recurse -Force $staging -ErrorAction SilentlyContinue
    }
}

function Connect-Antigravity {
    if ($agyCli -and (Invoke-Quiet $agyCli @('plugin', 'install', $RepositoryUrl))) {
        $script:done += T 'agyPlugin'
        $script:next += T 'nextAgy'
        return
    }

    $gitCli = Find-Command 'git' @((Join-Path $env:ProgramFiles 'Git\cmd\git.exe'))
    $pluginDir = Join-Path $HOME ".gemini\config\plugins\$PluginName"
    $placed = $false
    if ($gitCli -and (Test-Path (Join-Path $pluginDir '.git'))) {
        $placed = Invoke-Quiet $gitCli @('-C', $pluginDir, 'pull', '--ff-only', '--quiet')
    } elseif ($gitCli -and -not (Test-Path $pluginDir)) {
        $placed = Invoke-Quiet $gitCli @('clone', '--quiet', '--depth', '1', "$RepositoryUrl.git", $pluginDir)
    }
    # No Git, a failed pull or clone, or a copy unpacked earlier: the archive
    # replaces the folder.
    if (-not $placed) { $placed = Save-PluginArchive "$RepositoryUrl/archive/HEAD.zip" $pluginDir }
    if ($placed) {
        $script:done += T 'agyPlugin'
        $script:next += T 'nextAgy'
        return
    }

    $configPath = Join-Path $HOME '.gemini\config\mcp_config.json'
    try {
        $config = Read-JsonFile $configPath
        if (-not $config.PSObject.Properties['mcpServers']) { Set-JsonProperty $config 'mcpServers' ([pscustomobject]@{}) }
        Set-JsonProperty $config.mcpServers $ServerName ([pscustomobject]@{ serverUrl = $ServerUrl })
        Write-TextFile $configPath ($config | ConvertTo-Json -Depth 20)
        $script:done += T 'agyServer'
        $script:next += T 'nextAgy'
    } catch {
        $script:failed += T 'agyFail'
    }
}

# --- Gemini CLI ---------------------------------------------------------------
function Connect-Gemini {
    if (-not $geminiCli) { $script:failed += T 'geminiFail'; return }

    $ok = Invoke-Quiet $geminiCli @('extensions', 'install', $RepositoryUrl, '--auto-update', '--consent')
    if (-not $ok) {
        # Installing again over an existing extension is an error; it is fine.
        $ErrorActionPreference = 'Continue'
        try { $ok = [bool]((& $geminiCli extensions list 2>&1 | Out-String) -match [regex]::Escape($PluginName)) } catch { }
    }
    if ($ok) {
        $script:done += T 'geminiOk'
        $script:next += T 'nextGemini' $ServerName
    } else {
        $script:failed += T 'geminiFail'
    }
}

foreach ($client in $chosen) {
    Write-Step (T 'connecting' $client.Name)
    switch ($client.Key) {
        'claude' { Connect-Claude }
        'codex' { Connect-Codex }
        'antigravity' { Connect-Antigravity }
        'gemini' { Connect-Gemini }
    }
}

if ($chosen) { Write-Host '' }
if ($done) {
    Write-Host (T 'doneTitle') -ForegroundColor Green
    $done | ForEach-Object { Write-Status 'ok' 'Green' $_ }
}
if ($failed) {
    Write-Host (T 'failTitle') -ForegroundColor Red
    $failed | ForEach-Object { Write-Status '!!' 'Red' $_ }
}
if ($next) {
    Write-Host ''
    Write-Host (T 'nextTitle') -ForegroundColor Yellow
    $i = 0
    $next | ForEach-Object { $i++; Write-Host "  $i. $_" }
}

Complete-Run $(if ($checkOnly) { 'check' } elseif ($failed) { 'failed' } else { 'ok' })
