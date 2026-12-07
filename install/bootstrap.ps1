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
#
# This file must stay pure ASCII: Windows PowerShell 5.1 reads a script file
# without a byte order mark as ANSI, and "irm | iex" breaks on a file with
# one. German umlauts are therefore written as \u00fc escapes.
# The line below is written by scripts/configure.mjs - do not edit it by hand.

$Repository = 'example/workio-plugin'

$ErrorActionPreference = 'Stop'

$Texts = @{
    en = @{
        title        = 'Workio setup'
        checking     = 'Checking this computer...'
        missing      = 'not installed - will be installed now'
        allPresent   = 'Everything needed is already installed.'
        noWinget     = 'winget (the Windows app installer) is missing, so {0} cannot be installed automatically. Install "App Installer" from the Microsoft Store (https://apps.microsoft.com/detail/9NBLGGH4NNS1), then run this again.'
        permission   = 'To install {0}, Windows will ask for permission once. Click "Yes" in the window that appears.'
        pressEnter   = 'Press Enter to start'
        installing   = 'Installing {0}. A second window shows the progress and closes by itself. This can take several minutes - please wait...'
        installHere  = 'Installing {0}. This can take several minutes - please wait...'
        elevTitle    = 'Workio setup - installing'
        elevNote     = 'Installing {0}. This window closes by itself when it is done.'
        declined     = 'Permission was not given, so nothing was installed. Run this again and click "Yes".'
        installed    = 'installed'
        notInstalled = 'could not be installed'
        failed       = 'Could not install: {0}. Restart the computer and run this again, or ask your administrator.'
        pluginStep   = 'Connecting Workio to the AI apps on this computer'
    }
    de = @{
        title        = 'Workio-Einrichtung'
        checking     = 'Dieser Computer wird gepr\u00fcft...'
        missing      = 'nicht installiert - wird jetzt installiert'
        allPresent   = 'Alles N\u00f6tige ist bereits installiert.'
        noWinget     = 'winget (der App-Installer von Windows) fehlt, deshalb kann {0} nicht automatisch installiert werden. Installieren Sie den "App-Installer" aus dem Microsoft Store (https://apps.microsoft.com/detail/9NBLGGH4NNS1) und starten Sie die Einrichtung erneut.'
        permission   = 'F\u00fcr die Installation von {0} fragt Windows einmal nach Ihrer Erlaubnis. Klicken Sie im erscheinenden Fenster auf "Ja".'
        pressEnter   = 'Dr\u00fccken Sie die Eingabetaste, um zu beginnen'
        installing   = '{0} wird installiert. Ein zweites Fenster zeigt den Fortschritt und schlie\u00dft sich von selbst. Das kann einige Minuten dauern - bitte warten...'
        installHere  = '{0} wird installiert. Das kann einige Minuten dauern - bitte warten...'
        elevTitle    = 'Workio-Einrichtung - Installation'
        elevNote     = '{0} wird installiert. Dieses Fenster schlie\u00dft sich von selbst, sobald alles fertig ist.'
        declined     = 'Die Erlaubnis wurde nicht erteilt, deshalb wurde nichts installiert. Starten Sie die Einrichtung erneut und klicken Sie auf "Ja".'
        installed    = 'installiert'
        notInstalled = 'konnte nicht installiert werden'
        failed       = 'Nicht installiert: {0}. Starten Sie den Computer neu und f\u00fchren Sie die Einrichtung erneut aus, oder wenden Sie sich an Ihren Administrator.'
        pluginStep   = 'Workio wird mit den KI-Apps auf diesem Computer verbunden'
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

$tools = @(
    @{ Name = 'Git';         Command = 'git';  Id = 'Git.Git' },
    @{ Name = 'GitHub CLI';  Command = 'gh';   Id = 'GitHub.cli' },
    @{ Name = 'Node.js LTS'; Command = 'node'; Id = 'OpenJS.NodeJS.LTS' }
)

Write-Host ''
Write-Host (T 'title') -ForegroundColor White
Write-Host ''
Write-Host (T 'checking')

$missing = @()
foreach ($tool in $tools) {
    $version = Get-ToolVersion $tool.Command
    if ($null -eq $version) {
        $missing += $tool
        Write-Status '--' 'Yellow' "$($tool.Name) - $(T 'missing')"
    } else {
        Write-Status 'ok' 'Green' "$($tool.Name) $version".TrimEnd()
    }
}
Write-Host ''

$failed = @()

if (-not $missing) {
    Write-Host (T 'allPresent') -ForegroundColor Green
} elseif (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    $failed = @($missing | ForEach-Object { $_.Name })
    Write-Host (T 'noWinget' ($failed -join ', ')) -ForegroundColor Red
} else {
    $names = ($missing | ForEach-Object { $_.Name }) -join ', '
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)

    $result = 'no-winget'
    if (-not $isAdmin) {
        Write-Host (T 'permission' $names) -ForegroundColor Yellow
        if (Test-Interactive) { try { Read-Host (T 'pressEnter') | Out-Null } catch { } }
        Write-Step (T 'installing' $names)
        $result = Install-Elevated $missing
    }

    if ($result -eq 'declined') {
        Write-Host (T 'declined') -ForegroundColor Red
    } elseif ($result -eq 'no-winget') {
        # Already an administrator, or the administrator account has no
        # winget: install from this session, where Windows may ask per tool.
        Write-Step (T 'installHere' $names)
        foreach ($tool in $missing) {
            & winget install --id $tool.Id -e $wingetArgs.Split(' ')
        }
    }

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
    if ($failed -and $result -ne 'declined') {
        Write-Host ''
        Write-Host (T 'failed' ($failed -join ', ')) -ForegroundColor Red
    }
}

# --- Workio plugin -------------------------------------------------------------
if ($env:WORKIO_SKIP_PLUGIN -eq '1') { return }

Write-Host ''
Write-Step (T 'pluginStep')

# Run from a checkout: use the installer next to this file. Run through
# "irm | iex": there is no file, so fetch it from the same repository.
$local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'install.ps1' } else { $null }

if ($local -and (Test-Path $local)) {
    & $local
} else {
    Invoke-RestMethod "https://raw.githubusercontent.com/$Repository/main/install/install.ps1" | Invoke-Expression
}
