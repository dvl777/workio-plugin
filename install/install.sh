#!/usr/bin/env bash
# Installs the MSH workspace plugin for the AI clients found on this computer.
#
#   curl -fsSL https://raw.githubusercontent.com/<repository>/main/install/install.sh | bash
#
# Safe to run again: every step checks what is already there.
# The two lines below are written by scripts/configure.mjs - do not edit them by hand.

REPOSITORY="example/msh-plugin"
PLUGIN_NAME="msh"

set -euo pipefail
PLUGIN_ID="$PLUGIN_NAME@$PLUGIN_NAME"
done_steps=()
next_steps=()

step() { printf '\033[36m-> %s\033[0m\n' "$1"; }

# --- Claude Code / Claude Desktop -------------------------------------------
# Registering the marketplace in the user settings with autoUpdate is what
# keeps the plugin current: third-party marketplaces do not auto-update by
# default. Claude Desktop's Code tab reads the same settings file.
step "Claude: registering the plugin marketplace with automatic updates"

settings="$HOME/.claude/settings.json"
mkdir -p "$HOME/.claude"
[ -f "$settings" ] && cp "$settings" "$settings.bak"

# The settings file is JSON, so it is merged with a real JSON parser: node if
# present, otherwise the python3 that ships with macOS developer tools.
merge_js='
const fs = require("fs");
const [file, repo, name, id] = process.argv.slice(1);
const s = fs.existsSync(file) && fs.readFileSync(file, "utf8").trim() ? JSON.parse(fs.readFileSync(file, "utf8")) : {};
s.extraKnownMarketplaces = s.extraKnownMarketplaces || {};
s.extraKnownMarketplaces[name] = { source: { source: "github", repo }, autoUpdate: true };
s.enabledPlugins = s.enabledPlugins || {};
s.enabledPlugins[id] = true;
fs.writeFileSync(file, JSON.stringify(s, null, 2) + "\n");
'
merge_py='
import json, os, sys
file, repo, name, pid = sys.argv[1:]
s = {}
if os.path.exists(file) and open(file).read().strip():
    s = json.load(open(file))
s.setdefault("extraKnownMarketplaces", {})[name] = {"source": {"source": "github", "repo": repo}, "autoUpdate": True}
s.setdefault("enabledPlugins", {})[pid] = True
open(file, "w").write(json.dumps(s, indent=2) + "\n")
'

if command -v node >/dev/null 2>&1; then
    node -e "$merge_js" "$settings" "$REPOSITORY" "$PLUGIN_NAME" "$PLUGIN_ID"
    done_steps+=("Claude settings updated ($settings)")
elif command -v python3 >/dev/null 2>&1 && python3 -c 'import json' >/dev/null 2>&1; then
    python3 -c "$merge_py" "$settings" "$REPOSITORY" "$PLUGIN_NAME" "$PLUGIN_ID"
    done_steps+=("Claude settings updated ($settings)")
else
    next_steps+=("Claude: in the Code tab choose + > Add plugins > Add marketplace, enter $REPOSITORY and install \"$PLUGIN_NAME\"; then enable auto-update for it under Marketplaces.")
fi

if command -v claude >/dev/null 2>&1; then
    step "Claude Code: installing the plugin"
    claude plugin marketplace add "$REPOSITORY" >/dev/null 2>&1 || true
    claude plugin install "$PLUGIN_ID" --scope user >/dev/null 2>&1 || true
    done_steps+=("Claude Code plugin installed")
else
    next_steps+=("Claude Desktop: open the Code tab, choose + > Add plugins, and install \"$PLUGIN_NAME\".")
fi
next_steps+=("Claude: run /mcp, choose \"$PLUGIN_NAME\" and \"Authenticate\" (once).")

# --- Codex ------------------------------------------------------------------
if command -v codex >/dev/null 2>&1; then
    step "Codex: adding the plugin marketplace"
    codex plugin marketplace add "$REPOSITORY" >/dev/null 2>&1 || true
    done_steps+=("Codex marketplace added")
    next_steps+=("Codex: open /plugins, install \"$PLUGIN_NAME\", then start a new session.")
fi

# --- Gemini CLI ---------------------------------------------------------------
if command -v gemini >/dev/null 2>&1; then
    step "Gemini CLI: installing the extension with automatic updates"
    gemini extensions install "https://github.com/$REPOSITORY" --auto-update --consent >/dev/null 2>&1 || true
    done_steps+=("Gemini CLI extension installed")
    next_steps+=("Gemini CLI: run /mcp auth $PLUGIN_NAME (once).")
fi

printf '\n\033[32mDone:\033[0m\n'
for s in "${done_steps[@]}"; do printf '  - %s\n' "$s"; done
printf '\033[33mNext:\033[0m\n'
for s in "${next_steps[@]}"; do printf '  - %s\n' "$s"; done
