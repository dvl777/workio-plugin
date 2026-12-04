# Reports which development tools are installed, as JSON.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File check-env.ps1

$ErrorActionPreference = 'SilentlyContinue'

function Get-ToolInfo([string]$Command, [string[]]$Arguments, [string[]]$FallbackPaths) {
    $path = (Get-Command $Command -ErrorAction SilentlyContinue).Source

    if (-not $path) {
        foreach ($candidate in $FallbackPaths) {
            if (Test-Path $candidate) { $path = $candidate; break }
        }
    }

    if (-not $path) {
        return [ordered]@{ found = $false; version = $null; path = $null }
    }

    $version = (& $path @Arguments 2>$null | Select-Object -First 1)
    return [ordered]@{ found = $true; version = "$version".Trim(); path = $path }
}

$result = [ordered]@{
    os     = 'windows'
    winget = Get-ToolInfo 'winget' @('--version') @()
    node   = Get-ToolInfo 'node' @('--version') @("$env:ProgramFiles\nodejs\node.exe")
    npm    = Get-ToolInfo 'npm.cmd' @('--version') @("$env:ProgramFiles\nodejs\npm.cmd")
    git    = Get-ToolInfo 'git' @('--version') @("$env:ProgramFiles\Git\cmd\git.exe")
    gh     = Get-ToolInfo 'gh' @('--version') @("$env:ProgramFiles\GitHub CLI\gh.exe")
    python = Get-ToolInfo 'python' @('--version') @()
    uv     = Get-ToolInfo 'uv' @('--version') @()
    docker = Get-ToolInfo 'docker' @('--version') @("$env:ProgramFiles\Docker\Docker\resources\bin\docker.exe")
}

$result | ConvertTo-Json -Depth 3
