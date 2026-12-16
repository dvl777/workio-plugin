# Workio plugin: development notes

Connects AI clients to the Workio server and adds the company's base
skills. The server delivers everything else — company skills, prepared
commands, guides — so publishing in the admin panel reaches users without a
plugin release.

| Client | Reads | Updates |
|---|---|---|
| Claude Code, Claude Desktop (Code tab) | `.claude-plugin/`, `.mcp.json` | automatic (installer enables `autoUpdate`) |
| Codex (CLI, app) | `plugin.json`, `mcp.json`, `.agents/plugins/marketplace.json` | automatic at startup (undocumented, see below); now: `codex plugin marketplace upgrade workio` |
| Gemini CLI | `gemini-extension.json`, `GEMINI.md` | automatic (`--auto-update`) |
| Cursor | `.cursor-plugin/` | team marketplace with Auto Refresh only; `/add-plugin` installs never update |
| VS Code agent plugins | `plugin.json` / `.claude-plugin/` | via VS Code |

All clients share `skills/`.

### How updates really behave (checked 2026-12-06)

- **Claude Code** gets no `version` in `.claude-plugin/plugin.json`
  (`configure.mjs` leaves it out on purpose), so it tracks commits and
  auto-update delivers every pushed change. Still bump the version in
  `workio.config.json` for a release: the other clients' manifests, the
  `X-Workio-Plugin-Version` header and `get_plugin_info` all use it.
- **Codex** documents only the manual `codex plugin marketplace upgrade`. In
  practice (codex-cli 0.173+) every start compares each Git marketplace with
  the remote, pulls a new commit and reinstalls its plugins in the background.
  If Codex exits halfway, the plugin stays old and `upgrade` reports "already
  up to date"; opening `/plugins` reinstalls it
  ([openai/codex#65447](https://github.com/openai/codex/issues/65447)).
- **Cursor** follows the commit, not the `version` field.
  - Team marketplace imported from GitHub: Auto Refresh updates plugins on
    every push (at most once per 10 minutes). It needs the Cursor GitHub App on
    the repository and a Teams (one imported marketplace) or Enterprise plan;
    the admin can also press Refresh. Clients pick the update up after a
    restart or when the window regains focus.
  - `/add-plugin <github-url>`: pinned to the commit it was added from; Update
    and Reinstall bring back the same snapshot (known bug, no fix date).
  - The public Cursor Marketplace updates on its own, but every update waits
    for manual review.

Clients without reliable updates are covered by the server: the
`workio-update` skill compares `VERSION` with `get_plugin_info` and tells the
user when the plugin is behind.

## Install (users)

New computer — base tools (Git, GitHub CLI, Node.js LTS) plus the plugin:

```powershell
irm https://raw.githubusercontent.com/dvl777/workio-plugin/main/install/bootstrap.ps1 | iex
```

```bash
curl -fsSL https://raw.githubusercontent.com/dvl777/workio-plugin/main/install/bootstrap.sh | bash
```

Plugin only: the same URLs with `install.ps1` / `install.sh`. Tools only:
set `WORKIO_SKIP_PLUGIN=1` before running the bootstrap.

From a downloaded copy of the repository on Windows, double-click
`install\bootstrap.cmd` (or `install\install.cmd` for the plugin only):
Windows opens `.ps1` files in Notepad instead of running them. The `.cmd`
files run the `.ps1` next to them with `-ExecutionPolicy Bypass` and keep the
window open until a key is pressed.

The scripts first list what they found (tools with versions, AI apps), then
act. Missing tools are installed with one permission request: one elevated
winget run on Windows, one `sudo` password on macOS and Linux. With several AI
apps the user is asked "all of them?" and, after a no, about each one.

| Variable | Effect |
|---|---|
| `WORKIO_LANG=de` | Language of the texts (`en`, `de`). Default: the system language. The Workio dashboard sets it to its own interface language. |
| `WORKIO_YES=1` | Ask nothing; connect every app found. Also the behaviour without a terminal. |
| `WORKIO_CLIENTS=claude,codex` | Connect exactly these (`claude`, `codex`, `antigravity`, `gemini`), found or not. |
| `WORKIO_SKIP_PLUGIN=1` | Bootstrap only: install the tools, skip the plugin. |
| `WORKIO_CHECK=1` | Only show which tools and AI apps are there; change nothing. |
| `WORKIO_NO_ADMIN=1` | Bootstrap only: never ask for administrator rights. Windows: Git and GitHub CLI through winget for the user alone, Node.js LTS as the official `.zip` in `%LOCALAPPDATA%\Programs\nodejs`. macOS and Linux: what needs a password is skipped and reported. |

### Run by an AI assistant

The Workio dashboard offers a request to paste into an assistant instead of a
terminal; the server's `/install.md` tells the assistant the rest. For that
the scripts work without a terminal:

- Nothing is asked when no one can answer (no terminal, or `WORKIO_YES=1`).
- Administrator rights are asked for by the system, not by the script: the
  permission window on Windows; without a terminal the system's password
  window on macOS (`osascript … with administrator privileges`) and `pkexec`
  on Linux. With a terminal macOS and Linux keep using `sudo`.
- The last line printed is `WORKIO_RESULT=ok`, `failed`, `declined` (the
  permission or password was not given) or `check`, the same in every
  language. The exit status is 0, 1, 2 and 0, but PowerShell does not pass it
  on from `irm | iex`, where `exit` would close the user's window: there the
  line is the only signal.

The `.ps1` files must stay pure ASCII (German umlauts as `ü`): Windows
PowerShell 5.1 misreads UTF-8 files without a byte order mark, and
`irm | iex` fails on files with one.

What is automatic and what is not:

| Step | How |
|---|---|
| Git, GitHub CLI, Node.js | bootstrap: winget on Windows; Xcode Command Line Tools + Homebrew or official `.pkg` on macOS |
| Claude Desktop (Code tab), Claude Code | installer writes the marketplace with auto-update and the enabled plugin to `~/.claude/settings.json` (backup kept); Claude loads the plugin at its next start |
| Codex (app, CLI) | installer adds the marketplace and installs the plugin with `codex plugin add workio@workio` through the `codex` command line (also the one inside the app). Without a command line it only writes `[marketplaces.workio]` to `~/.codex/config.toml`, and the user installs the plugin under Plugins |
| Antigravity | installer: `agy plugin install` when `agy` exists (the app does not ship it); otherwise a Git clone into `~/.gemini/config/plugins/workio`, without Git the GitHub archive unpacked there; only when both fail the server in `~/.gemini/config/mcp_config.json` (no skills). Antigravity never updates that folder: the `workio-update` skill or a new installer run does |
| Gemini CLI | installer, through its CLI |
| Claude Desktop, Chat and Cowork tabs | user: Customize → Plugins → Add marketplace (these tabs do not read `~/.claude/settings.json`) |
| Signing in to the server (OAuth) | user, once per client: `/mcp` → `workio` → Authenticate, `codex mcp login workio`, `/mcp auth workio` |
| Claude Desktop chat, claude.ai | user: Settings → Connectors → Add custom connector |

The scripts do not install the AI clients themselves; users pick their own.

Manual alternatives:

- Claude Code: `/plugin marketplace add dvl777/workio-plugin`, then `/plugin install workio@workio`; enable auto-update for the marketplace under `/plugin` → Marketplaces.
- Codex: `codex plugin marketplace add dvl777/workio-plugin`, then `codex plugin add workio@workio` (or install from `/plugins`).
- Gemini CLI: `gemini extensions install https://github.com/dvl777/workio-plugin --auto-update`.
- Cursor (admin, Teams or Enterprise): Dashboard → Plugins & MCPs → New marketplace → Import from a repository, then enable Auto Refresh (installs the Cursor GitHub App). Avoid `/add-plugin <github-url>` for regular use: such installs never update.
- Claude Desktop chat (no plugins): Settings → Connectors → Add custom connector with the server URL.

## Skills in this plugin

| Skill | Purpose |
|---|---|
| `workio` | How to use the server's skills, commands and guides; working rules for non-technical users |
| `workio-setup-environment` | Checks and installs Git / Node.js / Python on demand, Docker only when a project cannot do without (`scripts/check-env.*`) |
| `workio-install-skill` | Installs a server skill locally when it ships scripts or assets |
| `workio-projects` | Sharing a project with colleagues and continuing one a colleague started: company project registry (`project_*` tools) plus GitHub |
| `workio-update` | Version check against the server (`get_plugin_info`) and connection troubleshooting |

## Maintaining

All client manifests are generated from `workio.config.json`:

```bash
node scripts/configure.mjs          # after editing workio.config.json
node scripts/configure.mjs --check  # CI: manifests current, skills valid
```

Releasing a version:

1. Bump `version` in `workio.config.json`, run `node scripts/configure.mjs`, commit, tag `vX.Y.Z`.
2. Set `WORKIO_PLUGIN_VERSION` (and `WORKIO_PLUGIN_MIN_VERSION` for breaking changes) on the server, so clients without auto-update are told to update.

Claude's manifest carries no version on purpose: Claude then treats every
commit as an update.

Before the first real release, replace the placeholders in `workio.config.json`
(`serverUrl`, `repository`, `homepage`) and in the install commands above.
