---
name: workio-setup-environment
description: Check and install the tools a project needs (Git, Node.js, optionally Python, in rare cases Docker) on Windows or macOS. Use before building anything that needs npm, git, a local dev server or a desktop app build, or when a command fails because a tool is missing.
---

# Setting up the environment

Install only what the current project needs, when it needs it:

| Project | Needs |
|---|---|
| Single HTML page, simple static site | nothing |
| Site or app with npm packages, dev server, Electron | Node.js LTS (≥ 20) |
| Web application with stored entries, chat bot (Cloudflare Worker with D1) | Node.js LTS (≥ 20); Wrangler comes with the project (`npx wrangler`), nothing to install globally |
| Version history, cloning templates | Git |
| Publishing to GitHub, GitHub Pages | Git + GitHub CLI (`gh`) |
| WordPress | WordPress Studio app, or Node.js for Playground CLI |
| Python scripts in a skill | Python 3 (or `uv`) |
| Software that only exists as a container, when the project's skill says so | Docker, see the section below |

Git and Node.js are the base: with them every default kind of project can
be built, tried and put online. Everything else is installed for one
project that needs it, never in advance.

## 1. Check what is there

Run the check script that matches the system and read its JSON output:

- Windows (PowerShell): `powershell -NoProfile -ExecutionPolicy Bypass -File "<this skill>/scripts/check-env.ps1"`
- macOS / Linux: `bash "<this skill>/scripts/check-env.sh"`

Each tool is reported as `{"found": true|false, "version": "..."}`.

## 2. Install what is missing

Tell the user in one sentence what you are about to install and that the
system may ask for confirmation once. Then:

**Windows** (winget is built into Windows 10/11):

```powershell
winget install --id OpenJS.NodeJS.LTS -e --accept-source-agreements --accept-package-agreements
winget install --id Git.Git -e --accept-source-agreements --accept-package-agreements
winget install --id GitHub.cli -e --accept-source-agreements --accept-package-agreements
winget install --id Python.Python.3.12 -e --accept-source-agreements --accept-package-agreements
```

A Windows confirmation dialog (UAC) may appear; ask the user to click "Yes".
New tools are not on PATH in the current shell: open a new shell, or call
them by full path (`C:\Program Files\nodejs\node.exe`, `C:\Program Files\Git\cmd\git.exe`).

**macOS**:

- Git: `xcode-select --install` opens a system dialog; ask the user to click
  "Install" and wait until it finishes.
- Node.js and GitHub CLI: if Homebrew exists (`brew --version`),
  `brew install node gh`; otherwise download the official `.pkg` (Node.js LTS
  from https://nodejs.org, GitHub CLI from https://github.com/cli/cli/releases)
  and open it with `open <file>.pkg` — the user confirms with their password.

The plugin's `install/bootstrap.ps1` / `install/bootstrap.sh` install Git,
GitHub CLI and Node.js in one go; suggest it when several tools are missing.

Signing in to GitHub (`gh auth login --web`) opens the browser; the user
completes it there. Never ask for or type a GitHub password or token.

## Docker: only when a project cannot do without

Docker is not part of the base. It needs virtualisation, administrator
rights, a restart and several gigabytes, and it must be running whenever the
project is used. Install it only when the project's skill or the brief calls
for something that exists only as a container and no hosted service replaces
it. Do not install it "to be prepared", and not for a local database when a
hosted one or a SQLite file does the job.

Before installing, tell the user what Docker is for in this project, that
the computer will ask for administrator rights and will restart, and wait
for a yes.

**Windows** (Docker Desktop):

1. Check that virtualisation is on:
   `(Get-CimInstance Win32_ComputerSystem).HypervisorPresent` or the
   "Virtualization" line in Task Manager, Performance, CPU. If it is switched
   off in the computer's firmware, stop: that is a setting the user or their
   IT support has to change, and you cannot.
2. `winget install --id Docker.DockerDesktop -e --accept-source-agreements --accept-package-agreements`
3. Restart when asked. After the restart the user opens Docker Desktop once
   and accepts its terms themselves; wait until it shows that it is running.

**macOS**: with Homebrew, `brew install colima docker docker-compose` and
`colima start` (no window, no licence dialog). Without Homebrew, download
Docker Desktop from https://www.docker.com/products/docker-desktop/ and open
it; the user confirms with their password and accepts the terms.

Then check with `docker info` that it answers. If the installation or the
first start fails twice, stop and tell the user in plain words; go back to
the project's skill and look for a way without Docker.

## 3. Verify

Run the check script again. Only continue with the project when the tools it
needs report `found: true`. If an installation fails twice, stop and explain
to the user what happened in plain words, with the error message.
