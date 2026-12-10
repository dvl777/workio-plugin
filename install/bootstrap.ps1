# Prepares a Windows computer for building sites and apps with AI:
# shows which of Git, GitHub CLI and Node.js LTS are there, installs the
# missing ones, then connects the Workio plugin to the AI apps it finds
# (install.ps1).
#
#   irm https://raw.githubusercontent.com/<repository>/main/install/bootstrap.ps1 | iex
#
# Safe to run again: tools that are already installed are skipped.
#   $env:WORKIO_SKIP_PLUGIN = '1'   install the tools only
#   $env:WORKIO_LANG = 'de'         language (en, de); default: the Windows language
#   $env:WORKIO_YES = '1'           ask nothing
#   $env:WORKIO_CHECK = '1'         only show what is there and what is missing; change nothing
#   $env:WORKIO_NO_ADMIN = '1'      never ask for administrator rights: install for this user only
#
# The last line printed is WORKIO_RESULT=ok, failed, declined (the permission
# was not given) or check. It reads the same in every language, for the AI
# assistant or the script that started this.
#
# This file must stay pure ASCII: Windows PowerShell 5.1 reads a script file
# without a byte order mark as ANSI, and "irm | iex" breaks on a file with
# one. German umlauts are therefore written as \u00fc escapes.
# The line below is written by scripts/configure.mjs - do not edit it by hand.

$Repository = 'dvl777/workio-plugin'

$ErrorActionPreference = 'Stop'

$Texts = @{
    en = @{
        title         = 'Workio setup'
        checking      = 'Checking this computer...'
        missing       = 'not installed - will be installed now'
        absent        = 'not installed'
        allPresent    = 'Everything needed is already installed.'
        noWinget      = 'winget (the Windows app installer) is missing, so {0} cannot be installed automatically. Install "App Installer" from the Microsoft Store (https://apps.microsoft.com/detail/9NBLGGH4NNS1), then run this again.'
        permission    = 'To install {0}, Windows will ask for permission once. Click "Yes" in the window that appears.'
        wouldAsk      = 'To install {0}, Windows will ask for permission once (administrator rights).'
        pressEnter    = 'Press Enter to start'
        installing    = 'Installing {0}. A second window shows the progress and closes by itself. This can take several minutes - please wait...'
        installHere   = 'Installing {0}. This can take several minutes - please wait...'
        userInstall   = 'Installing {0} for your user account only, without administrator rights. This can take several minutes - please wait...'
        elevTitle     = 'Workio setup - installing'
        elevNote      = 'Installing {0}. This window closes by itself when it is done.'
        declined      = 'Permission was not given, so nothing was installed. Run this again and click "Yes".'
        installed     = 'installed'
        notInstalled  = 'could not be installed'
        failed        = 'Could not install: {0}. Restart the computer and run this again, or ask your administrator.'
        failedNoAdmin = 'Could not install without administrator rights: {0}. Run the setup again and allow the permission request, or ask your administrator.'
        checkOnly     = 'Check only: nothing was changed.'
        pluginStep    = 'Connecting Workio to the AI apps on this computer'
    }
    de = @{
        title         = 'Workio-Einrichtung'
        checking      = 'Dieser Computer wird gepr\u00fcft...'
        missing       = 'nicht installiert - wird jetzt installiert'
        absent        = 'nicht installiert'
        allPresent    = 'Alles N\u00f6tige ist bereits installiert.'
        noWinget      = 'winget (der App-Installer von Windows) fehlt, deshalb kann {0} nicht automatisch installiert werden. Installieren Sie den "App-Installer" aus dem Microsoft Store (https://apps.microsoft.com/detail/9NBLGGH4NNS1) und starten Sie die Einrichtung erneut.'
        permission    = 'F\u00fcr die Installation von {0} fragt Windows einmal nach Ihrer Erlaubnis. Klicken Sie im erscheinenden Fenster auf "Ja".'
        wouldAsk      = 'F\u00fcr die Installation von {0} fragt Windows einmal nach Ihrer Erlaubnis (Administratorrechte).'
        pressEnter    = 'Dr\u00fccken Sie die Eingabetaste, um zu beginnen'
        installing    = '{0} wird installiert. Ein zweites Fenster zeigt den Fortschritt und schlie\u00dft sich von selbst. Das kann einige Minuten dauern - bitte warten...'
        installHere   = '{0} wird installiert. Das kann einige Minuten dauern - bitte warten...'
        userInstall   = '{0} wird nur f\u00fcr Ihr Benutzerkonto installiert, ohne Administratorrechte. Das kann einige Minuten dauern - bitte warten...'
        elevTitle     = 'Workio-Einrichtung - Installation'
        elevNote      = '{0} wird installiert. Dieses Fenster schlie\u00dft sich von selbst, sobald alles fertig ist.'
        declined      = 'Die Erlaubnis wurde nicht erteilt, deshalb wurde nichts installiert. Starten Sie die Einrichtung erneut und klicken Sie auf "Ja".'
        installed     = 'installiert'
        notInstalled  = 'konnte nicht installiert werden'
        failed        = 'Nicht installiert: {0}. Starten Sie den Computer neu und f\u00fchren Sie die Einrichtung erneut aus, oder wenden Sie sich an Ihren Administrator.'
        failedNoAdmin = 'Ohne Administratorrechte nicht installiert: {0}. F\u00fchren Sie die Einrichtung erneut aus und erlauben Sie die Abfrage, oder wenden Sie sich an Ihren Administrator.'
        checkOnly     = 'Nur Pr\u00fcfung: Es wurde nichts ge\u00e4ndert.'
        pluginStep    = 'Workio wird mit den KI-Apps auf diesem Computer verbunden'
    }
}

$Lang = "$env:WORKIO_LANG".ToLower()
if (-not $Texts.ContainsKey($Lang)) { $Lang = (Get-UICulture).TwoLetterISOLanguageName }
if (-not $Texts.ContainsKey($Lang)) { $Lang = 'en' }
# install.ps1 runs in this session next and follows the same choice.
$env:WORKIO_LANG = $Lang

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
# same in every language, and an exit status (0 ok or check, 1 failed,
# 2 declined). Pasted into a console ("irm | iex") there is no script to
# exit from, and "exit" would close the user's window; the line is then the
# only reliable signal.
function Complete-Run([string]$Status) {
    $code = @{ ok = 0; check = 0; failed = 1; declined = 2 }[$Status]
    Write-Host ''
    Write-Host "WORKIO_RESULT=$Status"
    $global:LASTEXITCODE = $code
    if ($PSCommandPath) { exit $code }
}

# winget installs into a new PATH entry that the current session does not
# see; reload it so the next checks (and the plugin installer) find the tools.
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

function Get-ToolVersion([string]$Command) {
    if (-not (Get-Command $Command -ErrorAction SilentlyContinue)) { return $null }
    $version = ''
    try {
        $line = "$(& $Command --version 2>$null | Select-Object -First 1)"
        if ($line -match '\d+(\.\d+)+') { $version = $Matches[0] }
    } catch { }
    return $version
}

$wingetArgs = '--silent --accept-source-agreements --accept-package-agreements'

# One elevated PowerShell installs every missing tool, so Windows asks for
# permission once instead of once per tool. Only the installs are elevated:
# when an administrator's password is entered for a standard user, an elevated
# script runs as that administrator, and the plugin would land in their profile.
# Returns 'ok', 'declined' or 'no-winget' (the administrator has no winget).
function Install-Elevated($Missing) {
    $names = ($Missing | ForEach-Object { $_.Name }) -join ', '
    $ids = ($Missing | ForEach-Object { "'$($_.Id)'" }) -join ', '
    $quote = { param($s) $s.Replace("'", "''") }
    $script = @"
`$Host.UI.RawUI.WindowTitle = '$(& $quote (T 'elevTitle'))'
Write-Host '$(& $quote (T 'elevNote' $names))'
Write-Host ''
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { exit 9 }
foreach (`$id in @($ids)) {
    Write-Host "-> `$id" -ForegroundColor Cyan
    & winget install --id `$id -e $wingetArgs
}
exit 0
"@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
    try {
        $process = Start-Process powershell.exe -Verb RunAs -Wait -PassThru -ArgumentList @(
            '-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded
        )
    } catch {
        return 'declined'
    }
    if ($process.ExitCode -eq 9) { return 'no-winget' }
    return 'ok'
}

function Add-UserPath([string]$Directory) {
    $entries = @("$([Environment]::GetEnvironmentVariable('Path', 'User'))".Split(';') | Where-Object { $_ })
    if ($entries -contains $Directory) { return }
    [Environment]::SetEnvironmentVariable('Path', (($entries + $Directory) -join ';'), 'User')
}

# Node.js has no installer for a single user, so the official .zip of the
# newest LTS release is unpacked into the user's own Programs folder and that
# folder is added to the user's PATH.
function Install-NodeForUser {
    $target = Join-Path $env:LOCALAPPDATA 'Programs\nodejs'
    if (-not (Test-Path (Join-Path $target 'node.exe'))) {
        $arch = if ("$env:PROCESSOR_ARCHITECTURE $env:PROCESSOR_ARCHITEW6432" -match 'ARM64') { 'arm64' } else { 'x64' }
        # Windows PowerShell 5.1 hands a JSON array down the pipeline as one
        # object; taking it from a variable enumerates it.
        $index = Invoke-RestMethod 'https://nodejs.org/dist/index.json'
        $release = $index | Where-Object { $_.lts -and $_.files -contains "win-$arch-zip" } | Select-Object -First 1
        $name = "node-$($release.version)-win-$arch"
        $base = "https://nodejs.org/dist/$($release.version)"
        $work = Join-Path ([IO.Path]::GetTempPath()) "workio-node-$PID"
        $zip = Join-Path $work "$name.zip"

        New-Item -ItemType Directory -Force $work | Out-Null
        try {
            # The progress bar of Windows PowerShell 5.1 slows a download down many times over.
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest "$base/$name.zip" -OutFile $zip -UseBasicParsing
            $sums = "$(Invoke-RestMethod "$base/SHASUMS256.txt")"
            $hash = (Get-FileHash $zip -Algorithm SHA256).Hash
            if ($sums -notmatch "(?im)^$hash\s+$([regex]::Escape("$name.zip"))\s*$") { throw "Node.js: the download is damaged ($name.zip)." }

            # tar ships with Windows 10 and later and unpacks the many small
            # files far faster than Expand-Archive.
            if (Get-Command tar.exe -ErrorAction SilentlyContinue) { & tar.exe -xf $zip -C $work }
            else { Expand-Archive $zip -DestinationPath $work -Force }

            # Left over from an interrupted run: there is no node.exe in it.
            if (Test-Path $target) { Remove-Item $target -Recurse -Force }
            New-Item -ItemType Directory -Force (Split-Path -Parent $target) | Out-Null
            Move-Item (Join-Path $work $name) $target
        } finally {
            Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Add-UserPath $target
}

# Without administrator rights: Git has an installer for a single user and
# GitHub CLI a portable package, both through winget; Node.js comes as a .zip.
function Install-ForUser($Tool) {
    if ($Tool.Command -eq 'node') { Install-NodeForUser; return }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { return }
    & winget install --id $Tool.Id -e --scope user $wingetArgs.Split(' ')
}

$tools = @(
    @{ Name = 'Git';         Command = 'git';  Id = 'Git.Git' },
    @{ Name = 'GitHub CLI';  Command = 'gh';   Id = 'GitHub.cli' },
    @{ Name = 'Node.js LTS'; Command = 'node'; Id = 'OpenJS.NodeJS.LTS' }
)

$checkOnly = $env:WORKIO_CHECK -eq '1'
$noAdmin = $env:WORKIO_NO_ADMIN -eq '1'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

Write-Host ''
Write-Host (T 'title') -ForegroundColor White
Write-Host ''
Write-Host (T 'checking')

$missing = @()
$missingText = if ($checkOnly) { T 'absent' } else { T 'missing' }
foreach ($tool in $tools) {
    $version = Get-ToolVersion $tool.Command
    if ($null -eq $version) {
        $missing += $tool
        Write-Status '--' 'Yellow' "$($tool.Name) - $missingText"
    } else {
        Write-Status 'ok' 'Green' "$($tool.Name) $version".TrimEnd()
    }
}
Write-Host ''

$names = ($missing | ForEach-Object { $_.Name }) -join ', '
$failed = @()
$status = 'ok'
$attempted = $false

if (-not $missing) {
    Write-Host (T 'allPresent') -ForegroundColor Green
} elseif ($checkOnly) {
    if (-not $isAdmin -and -not $noAdmin) { Write-Host (T 'wouldAsk' $names) -ForegroundColor Yellow }
} elseif ($noAdmin -and -not $isAdmin) {
    $attempted = $true
    Write-Step (T 'userInstall' $names)
    foreach ($tool in $missing) {
        try { Install-ForUser $tool }
        catch { Write-Host "   $($tool.Name): $($_.Exception.Message)" -ForegroundColor DarkGray }
    }
} elseif (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    $failed = @($missing | ForEach-Object { $_.Name })
    $status = 'failed'
    Write-Host (T 'noWinget' $names) -ForegroundColor Red
} else {
    $attempted = $true
    $result = 'no-winget'
    if (-not $isAdmin) {
        Write-Host (T 'permission' $names) -ForegroundColor Yellow
        if (Test-Interactive) { try { Read-Host (T 'pressEnter') | Out-Null } catch { } }
        Write-Step (T 'installing' $names)
        $result = Install-Elevated $missing
    }

    if ($result -eq 'declined') {
        $status = 'declined'
        Write-Host (T 'declined') -ForegroundColor Red
    } elseif ($result -eq 'no-winget') {
        # Already an administrator, or the administrator account has no
        # winget: install from this session, where Windows may ask per tool.
        Write-Step (T 'installHere' $names)
        foreach ($tool in $missing) {
            & winget install --id $tool.Id -e $wingetArgs.Split(' ')
        }
    }
}

if ($attempted) {
    Update-SessionPath
    Write-Host ''
    foreach ($tool in $missing) {
        $version = Get-ToolVersion $tool.Command
        if ($null -eq $version) {
            $failed += $tool.Name
            Write-Status '!!' 'Red' "$($tool.Name) - $(T 'notInstalled')"
        } else {
            Write-Status 'ok' 'Green' "$($tool.Name) $version - $(T 'installed')"
        }
    }
    if ($failed -and $status -ne 'declined') {
        $status = 'failed'
        Write-Host ''
        Write-Host (T $(if ($noAdmin) { 'failedNoAdmin' } else { 'failed' }) ($failed -join ', ')) -ForegroundColor Red
    }
}

# --- Workio plugin -------------------------------------------------------------
if ($env:WORKIO_SKIP_PLUGIN -ne '1') {
    if (-not $checkOnly) {
        Write-Host ''
        Write-Step (T 'pluginStep')
    }

    # Run from a checkout: use the installer next to this file. Run through
    # "irm | iex": there is no file, so fetch it from the same repository.
    $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'install.ps1' } else { $null }

    # Told that it is one part of this run, install.ps1 leaves the last line
    # and the exit to this script, and reports through $LASTEXITCODE.
    $env:WORKIO_NESTED = '1'
    $global:LASTEXITCODE = 0
    try {
        if ($local -and (Test-Path $local)) {
            & $local
        } else {
            Invoke-RestMethod "https://raw.githubusercontent.com/$Repository/main/install/install.ps1" | Invoke-Expression
        }
    } finally {
        Remove-Item Env:WORKIO_NESTED -ErrorAction SilentlyContinue
    }
    if ($LASTEXITCODE -ne 0 -and $status -eq 'ok') { $status = 'failed' }
}

if ($checkOnly) {
    Write-Host ''
    Write-Host (T 'checkOnly')
    $status = 'check'
}

Complete-Run $status
