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

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/example/msh-plugin/main/install/install.ps1 | iex
```

macOS / Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/example/msh-plugin/main/install/install.sh | bash
```

The installer registers the marketplace for Claude with automatic updates,
and installs or registers the plugin for Codex and Gemini CLI when they are
present. Then sign in once: `/mcp` → `msh` → Authenticate (Claude Code),
`codex mcp login msh`, or `/mcp auth msh` (Gemini CLI).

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
| `msh-setup-environment` | Checks and installs Git / Node.js / Python on demand (`scripts/check-env.*`) |
| `msh-install-skill` | Installs a server skill locally when it ships scripts or assets |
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
