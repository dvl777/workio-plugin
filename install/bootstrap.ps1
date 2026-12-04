# Prepares a Windows computer for building sites and apps with AI:
# installs Git, GitHub CLI and Node.js LTS, then installs the Workio plugin for
# every AI client it finds (install.ps1).
#
#   irm https://raw.githubusercontent.com/<repository>/main/install/bootstrap.ps1 | iex
#
# Safe to run again: tools that are already installed are skipped.
# Set $env:WORKIO_SKIP_PLUGIN = '1' to install the tools only.
# The line below is written by scripts/configure.mjs - do not edit it by hand.

$Repository = 'example/workio-plugin'

$ErrorActionPreference = 'Stop'

function Write-Step([string]$Text) { Write-Host "-> $Text" -ForegroundColor Cyan }

# winget installs into a new PATH entry that the current session does not
# see; reload it so the next checks (and the plugin installer) find the tools.
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'winget is missing. Install "App Installer" from the Microsoft Store (https://apps.microsoft.com/detail/9NBLGGH4NNS1), then run this again.' -ForegroundColor Red
    return
}

$tools = @(
    @{ Name = 'Git';         Command = 'git';  Id = 'Git.Git' },
    @{ Name = 'GitHub CLI';  Command = 'gh';   Id = 'GitHub.cli' },
    @{ Name = 'Node.js LTS'; Command = 'node'; Id = 'OpenJS.NodeJS.LTS' }
)

$installed = @()
$failed = @()

foreach ($tool in $tools) {
    if (Get-Command $tool.Command -ErrorAction SilentlyContinue) {
        Write-Host "   $($tool.Name): already installed" -ForegroundColor DarkGray
        continue
    }

    Write-Step "Installing $($tool.Name) (Windows may ask for confirmation - click Yes)"
    & winget install --id $tool.Id -e --silent --accept-source-agreements --accept-package-agreements
    Update-SessionPath

    if (Get-Command $tool.Command -ErrorAction SilentlyContinue) { $installed += $tool.Name }
    else { $failed += $tool.Name }
}

Write-Host ''
if ($installed) { Write-Host "Installed: $($installed -join ', ')" -ForegroundColor Green }
if ($failed) {
    Write-Host "Could not install: $($failed -join ', '). Restart the computer and run this again, or ask your administrator." -ForegroundColor Red
}

# --- Workio plugin -------------------------------------------------------------
if ($env:WORKIO_SKIP_PLUGIN -eq '1') { return }

Write-Host ''
Write-Step 'Installing the Workio plugin for the AI clients on this computer'

# Run from a checkout: use the installer next to this file. Run through
# "irm | iex": there is no file, so fetch it from the same repository.
$local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'install.ps1' } else { $null }

if ($local -and (Test-Path $local)) {
    & $local
} else {
    Invoke-RestMethod "https://raw.githubusercontent.com/$Repository/main/install/install.ps1" | Invoke-Expression
}
