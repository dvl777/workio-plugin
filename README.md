# MSH Workspace plugin

Connects AI clients to the MSH workspace server and adds the company's base
skills. The server delivers everything else — company skills, prepared
commands, guides — so publishing in the admin panel reaches users without a
plugin release.

| Client | Reads | Updates |
|---|---|---|
| Claude Code, Claude Desktop (Code tab) | `.claude-plugin/`, `.mcp.json` | automatic (installer enables `autoUpdate`) |
| Codex (CLI, app) | `plugin.json`, `mcp.json`, `.agents/plugins/marketplace.json` | `codex plugin marketplace upgrade msh` |
| Gemini CLI | `gemini-extension.json`, `GEMINI.md` | automatic (`--auto-update`) |
| Cursor | `.cursor-plugin/` | team marketplace auto-refresh |
| VS Code agent plugins | `plugin.json` / `.claude-plugin/` | via VS Code |

All clients share `skills/`.

## Install (users)

New computer — base tools (Git, GitHub CLI, Node.js LTS) plus the plugin:

```powershell
irm https://raw.githubusercontent.com/example/msh-plugin/main/install/bootstrap.ps1 | iex
```

```bash
curl -fsSL https://raw.githubusercontent.com/example/msh-plugin/main/install/bootstrap.sh | bash
```

Plugin only: the same URLs with `install.ps1` / `install.sh`. Tools only:
set `MSH_SKIP_PLUGIN=1` before running the bootstrap.

What is automatic and what is not:

| Step | How |
|---|---|
| Git, GitHub CLI, Node.js | bootstrap: winget on Windows; Xcode Command Line Tools + Homebrew or official `.pkg` on macOS |
| Claude marketplace with auto-update | installer writes `~/.claude/settings.json` (backup kept) |
| Claude Code, Codex, Gemini CLI plugin | installer, through each client's CLI when it is installed |
| Claude Desktop plugin, Codex app plugin | user: Code tab → + → Add plugins / Codex → `/plugins` (one click, marketplace already added) |
| Signing in to the server (OAuth) | user, once per client: `/mcp` → `msh` → Authenticate, `codex mcp login msh`, `/mcp auth msh` |
| Claude Desktop chat, claude.ai | user: Settings → Connectors → Add custom connector |

The scripts do not install the AI clients themselves; users pick their own.

Manual alternatives:

- Claude Code: `/plugin marketplace add example/msh-plugin`, then `/plugin install msh@msh`; enable auto-update for the marketplace under `/plugin` → Marketplaces.
- Codex: `codex plugin marketplace add example/msh-plugin`, then install from `/plugins`.
- Gemini CLI: `gemini extensions install https://github.com/example/msh-plugin --auto-update`.
- Cursor: Dashboard → Plugins & MCPs → Add Marketplace → Import from repo.
- Claude Desktop chat (no plugins): Settings → Connectors → Add custom connector with the server URL.

## Skills in this plugin

| Skill | Purpose |
|---|---|
| `msh-workspace` | How to use the server's skills, commands and guides; working rules for non-technical users |
| `msh-setup-environment` | Checks and installs Git / Node.js / Python on demand, Docker only when a project cannot do without (`scripts/check-env.*`) |
| `msh-install-skill` | Installs a server skill locally when it ships scripts or assets |
| `msh-projects` | Sharing a project with colleagues and continuing one a colleague started: company project registry (`project_*` tools) plus GitHub |
| `msh-update` | Version check against the server (`get_plugin_info`) and connection troubleshooting |

## Maintaining

All client manifests are generated from `msh.config.json`:

```bash
node scripts/configure.mjs          # after editing msh.config.json
node scripts/configure.mjs --check  # CI: manifests current, skills valid
```

Releasing a version:

1. Bump `version` in `msh.config.json`, run `node scripts/configure.mjs`, commit, tag `vX.Y.Z`.
2. Set `MSH_PLUGIN_VERSION` (and `MSH_PLUGIN_MIN_VERSION` for breaking changes) on the server, so clients without auto-update are told to update.

Claude's manifest carries no version on purpose: Claude then treats every
commit as an update.

Before the first real release, replace the placeholders in `msh.config.json`
(`serverUrl`, `repository`, `homepage`) and in the install commands above.
