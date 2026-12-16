# Workio

Skills, prepared commands and guides for building websites and apps with AI.
Your assistant gets Workio's shared ones, your own, and your team's if you
work in a company. Anything published on [workio.qwe.sh](https://workio.qwe.sh)
reaches your assistant at once, without updating the plugin.

## Getting started

1. Sign in to Workio once. In Antigravity: the Accounts tab of this page,
   "Sign in", then paste the code the browser shows. In other apps, sign in
   when the app asks, or tell your assistant "Sign in to Workio".
2. Ask, for example, "Which ready-made commands and guides does Workio have
   for me?" or "Build me a landing page for my business".

## What is included

- **workio**: how to use Workio's skills, commands and guides.
- **workio-setup-environment**: checks and installs the tools a project
  needs (Git, Node.js, optionally Python).
- **workio-install-skill**: installs a Workio skill on this computer when it
  ships scripts or files.
- **workio-projects**: share a project with colleagues and continue one a
  colleague started.
- **workio-update**: keeps the plugin current and fixes connection problems.

## Install

Windows (PowerShell):

```powershell
irm https://workio.qwe.sh/install.ps1 | iex
```

macOS and Linux:

```bash
curl -fsSL https://workio.qwe.sh/install.sh | bash
```

The installer connects Claude, Codex, Antigravity and Gemini CLI, whichever
are on the computer. Details for developers: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
