#!/usr/bin/env bash
# Connects the Workio plugin to the AI apps found on this computer: Claude
# (Desktop and Code), Codex (app and CLI), Antigravity and Gemini CLI. Shows
# what it found and lets the user choose when there is more than one.
#
#   curl -fsSL https://raw.githubusercontent.com/<repository>/main/install/install.sh | bash
#
# Safe to run again: every step checks what is already there.
#   WORKIO_LANG=de                language (en, de); default: the system language
#   WORKIO_YES=1                  ask nothing, connect every app found
#   WORKIO_CLIENTS=claude,codex   connect exactly these (claude, codex, antigravity, gemini)
#   WORKIO_CHECK=1                only show which apps are there; change nothing
#
# The last line printed is WORKIO_RESULT=ok, failed or check, and the exit
# status is 0, 1 or 0. The line reads the same in every language, for the AI
# assistant or the script that started this. As a part of bootstrap.sh
# (WORKIO_NESTED=1) the line is left to it.
#
# Only bash builtins may be relied on outside a client's own section: the
# script must get through on a bare system (CI runs it with PATH=/bin).
# The four lines below are written by scripts/configure.mjs - do not edit them by hand.

REPOSITORY="dvl777/workio-plugin"
PLUGIN_NAME="workio"
SERVER_NAME="workio"
SERVER_URL="https://workio.qwe.sh/mcp"

set -euo pipefail
PLUGIN_ID="$PLUGIN_NAME@$PLUGIN_NAME"
REPOSITORY_URL="https://github.com/$REPOSITORY"
os="$(uname -s 2>/dev/null || echo unknown)"

# --- Language -------------------------------------------------------------------
case "${WORKIO_LANG:-}" in
    de | DE) lang="de" ;;
    en | EN) lang="en" ;;
    *)
        locale="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
        # Terminal on a Mac does not always export the language; the system
        # setting ("de_DE", "en_DE": language first) is the reliable source.
        if [ "$os" = "Darwin" ]; then locale="$(defaults read -g AppleLocale 2>/dev/null || printf '%s' "$locale")"; fi
        case "$locale" in de*) lang="de" ;; *) lang="en" ;; esac
        ;;
esac

# t KEY [ARGS...]: the text in the chosen language; %s takes the arguments.
t() {
    local key="$1" text=""
    shift
    case "$lang:$key" in
        en:found_title)     text='AI apps on this computer:' ;;
        de:found_title)     text='KI-Apps auf diesem Computer:' ;;
        en:not_found)       text='not found' ;;
        de:not_found)       text='nicht gefunden' ;;
        en:none_found)      text='No AI app was found. Claude is prepared anyway: install Claude Desktop from https://claude.com/download and Workio will already be there.' ;;
        de:none_found)      text='Es wurde keine KI-App gefunden. Claude wird trotzdem vorbereitet: Installieren Sie Claude Desktop von https://claude.com/download, dann ist Workio dort bereits vorhanden.' ;;
        en:ask_all)         text='Connect Workio to all %s apps (%s)?' ;;
        de:ask_all)         text='Workio mit allen %s Apps verbinden (%s)?' ;;
        en:ask_each_intro)  text='OK - you will now be asked about each app separately.' ;;
        de:ask_each_intro)  text='In Ordnung - Sie werden jetzt zu jeder App einzeln gefragt.' ;;
        en:ask_one)         text='Connect Workio to %s?' ;;
        de:ask_one)         text='Workio mit %s verbinden?' ;;
        en:yes_no)          text='[Y/n]' ;;
        de:yes_no)          text='[J/n]' ;;
        en:none_chosen)     text='No app was chosen, so nothing was changed.' ;;
        de:none_chosen)     text='Es wurde keine App ausgewählt, deshalb wurde nichts geändert.' ;;
        en:check_only)      text='Check only: nothing was changed.' ;;
        de:check_only)      text='Nur Prüfung: Es wurde nichts geändert.' ;;
        en:connecting)      text='Connecting %s...' ;;
        de:connecting)      text='%s wird verbunden...' ;;
        en:bad_json)        text='%s: could not read %s (it is damaged). Repair or delete that file, then run this again.' ;;
        de:bad_json)        text='%s: %s konnte nicht gelesen werden (die Datei ist beschädigt). Reparieren oder löschen Sie die Datei und starten Sie die Einrichtung erneut.' ;;
        en:claude_ok)       text='Claude: Workio is registered and updates itself' ;;
        de:claude_ok)       text='Claude: Workio ist eingetragen und aktualisiert sich selbst' ;;
        en:claude_fail)     text='Claude: the settings could not be changed' ;;
        de:claude_fail)     text='Claude: Die Einstellungen konnten nicht geändert werden' ;;
        en:codex_ok)        text='Codex: Workio was added to the plugin list' ;;
        de:codex_ok)        text='Codex: Workio wurde zur Plugin-Liste hinzugefügt' ;;
        en:codex_installed) text='Codex: the Workio plugin is installed' ;;
        de:codex_installed) text='Codex: Das Workio-Plugin ist installiert' ;;
        en:codex_fail)      text='Codex: Workio could not be added' ;;
        de:codex_fail)      text='Codex: Workio konnte nicht hinzugefügt werden' ;;
        en:agy_plugin)      text='Antigravity: the Workio plugin is installed' ;;
        de:agy_plugin)      text='Antigravity: Das Workio-Plugin ist installiert' ;;
        en:agy_server)      text='Antigravity: the Workio server is connected' ;;
        de:agy_server)      text='Antigravity: Der Workio-Server ist verbunden' ;;
        en:agy_fail)        text='Antigravity: Workio could not be connected' ;;
        de:agy_fail)        text='Antigravity: Workio konnte nicht verbunden werden' ;;
        en:gemini_ok)       text='Gemini CLI: the Workio extension is installed and updates itself' ;;
        de:gemini_ok)       text='Gemini CLI: Die Workio-Erweiterung ist installiert und aktualisiert sich selbst' ;;
        en:gemini_fail)     text='Gemini CLI: the Workio extension could not be installed' ;;
        de:gemini_fail)     text='Gemini CLI: Die Workio-Erweiterung konnte nicht installiert werden' ;;
        en:done_title)      text='Done:' ;;
        de:done_title)      text='Erledigt:' ;;
        en:fail_title)      text='Did not work:' ;;
        de:fail_title)      text='Hat nicht funktioniert:' ;;
        en:next_title)      text='What you still need to do:' ;;
        de:next_title)      text='Das müssen Sie noch selbst tun:' ;;
        en:next_desktop)    text='Claude Desktop: close it completely and open it again. In the Code tab type /mcp, choose "%s" and "Authenticate" (only once).' ;;
        de:next_desktop)    text='Claude Desktop: Schließen Sie die App vollständig und öffnen Sie sie erneut. Geben Sie im Tab "Code" /mcp ein, wählen Sie "%s" und "Authenticate" (nur einmal).' ;;
        en:next_cowork)     text='Claude Desktop, Chat and Cowork tabs (optional): Customize > Plugins > Add marketplace, and enter %s' ;;
        de:next_cowork)     text='Claude Desktop, Tabs "Chat" und "Cowork" (optional): Customize > Plugins > Add marketplace, dort %s eingeben' ;;
        en:next_claude_cli) text='Claude Code: start it again, type /mcp, choose "%s" and "Authenticate" (only once).' ;;
        de:next_claude_cli) text='Claude Code: Starten Sie es neu, geben Sie /mcp ein, wählen Sie "%s" und "Authenticate" (nur einmal).' ;;
        en:next_manual)     text='Claude: the settings could not be written automatically. In the Code tab choose + > Add plugins > Add marketplace, enter %s and install "%s".' ;;
        de:next_manual)     text='Claude: Die Einstellungen konnten nicht automatisch geschrieben werden. Wählen Sie im Tab "Code" + > Add plugins > Add marketplace, geben Sie %s ein und installieren Sie "%s".' ;;
        en:next_git)        text='Claude needs Git to load the plugin, and Git is missing on this computer. Run the full setup (the one that also installs the tools).' ;;
        de:next_git)        text='Claude braucht Git, um das Plugin zu laden, und Git fehlt auf diesem Computer. Führen Sie die vollständige Einrichtung aus (die auch die Werkzeuge installiert).' ;;
        en:next_codex)      text='Codex: open Plugins, install "%s" and sign in when asked. Then start a new chat.' ;;
        de:next_codex)      text='Codex: Öffnen Sie "Plugins", installieren Sie "%s" und melden Sie sich an, wenn Sie gefragt werden. Beginnen Sie danach einen neuen Chat.' ;;
        en:next_codex_sign_in) text='Codex: restart it and write in a new chat: "Sign in to Workio". A browser window opens; sign in there (only once), then start another new chat.' ;;
        de:next_codex_sign_in) text='Codex: Starten Sie die App neu und schreiben Sie in einem neuen Chat: "Melde mich bei Workio an". Es öffnet sich ein Browserfenster; melden Sie sich dort an (nur einmal) und beginnen Sie danach noch einen neuen Chat.' ;;
        en:next_agy)        text='Antigravity: restart it, then Plugins > Installed > Workio > Accounts > "Sign in". Paste the code the browser shows into Antigravity (only once).' ;;
        de:next_agy)        text='Antigravity: Starten Sie die App neu, dann Plugins > Installed > Workio > Accounts > "Sign in". Fügen Sie den Code, den der Browser anzeigt, in Antigravity ein (nur einmal).' ;;
        en:next_gemini)     text='Gemini CLI: type /mcp auth %s (only once).' ;;
        de:next_gemini)     text='Gemini CLI: Geben Sie /mcp auth %s ein (nur einmal).' ;;
    esac
    # shellcheck disable=SC2059
    printf "$text" "$@"
}

step() { printf '\033[36m-> %s\033[0m\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

# mark ok|none|bad TEXT: one line of a status list.
mark() {
    local color sign
    case "$1" in
        ok) color=32; sign='ok' ;;
        none) color=90; sign='--' ;;
        *) color=31; sign='!!' ;;
    esac
    printf '  \033[%sm[%s]\033[0m %s\n' "$color" "$sign" "$2"
}

# "curl | bash" leaves the script itself on stdin, so answers are read from
# the terminal. Without one (CI, WORKIO_YES=1) nothing is asked.
can_ask() {
    [ "${WORKIO_YES:-0}" != "1" ] && ( : </dev/tty >/dev/tty ) 2>/dev/null
}

# Enter means yes.
ask_yes() {
    local reply=""
    printf '%s %s ' "$1" "$(t yes_no)" >/dev/tty
    read -r reply </dev/tty || reply=""
    case "$reply" in n* | N*) return 1 ;; *) return 0 ;; esac
}

# On a Mac without the Command Line Tools /usr/bin/python3 and /usr/bin/git
# are only stubs that open an "install developer tools" dialog, so they are
# not even tried.
mac_stub() { [ "$os" = "Darwin" ] && ! xcode-select -p >/dev/null 2>&1; }
have_python() { have python3 && ! mac_stub && python3 -c 'import json' >/dev/null 2>&1; }
have_git() { have git && ! mac_stub; }

# The settings files are JSON, so they are merged with a real JSON parser:
# node if present, otherwise python3. Exit 3 means the file is not valid JSON.
merge_js='
const fs = require("fs");
const [mode, file, a, b, c] = process.argv.slice(1);
const raw = fs.existsSync(file) ? fs.readFileSync(file, "utf8") : "";
let s = {};
try { if (raw.trim()) s = JSON.parse(raw); } catch { process.exit(3); }
if (!s || typeof s !== "object" || Array.isArray(s)) process.exit(3);
if (mode === "claude") {
    s.extraKnownMarketplaces = s.extraKnownMarketplaces || {};
    s.extraKnownMarketplaces[b] = { source: { source: "github", repo: a }, autoUpdate: true };
    s.enabledPlugins = s.enabledPlugins || {};
    s.enabledPlugins[c] = true;
} else {
    s.mcpServers = s.mcpServers || {};
    s.mcpServers[a] = { serverUrl: b };
}
fs.writeFileSync(file, JSON.stringify(s, null, 2) + "\n");
'
merge_py='
import json, os, sys
mode, file, a, b, c = (sys.argv[1:] + ["", "", ""])[:5]
s = {}
raw = open(file).read() if os.path.exists(file) else ""
try:
    if raw.strip():
        s = json.loads(raw)
except ValueError:
    sys.exit(3)
if not isinstance(s, dict):
    sys.exit(3)
if mode == "claude":
    s.setdefault("extraKnownMarketplaces", {})[b] = {"source": {"source": "github", "repo": a}, "autoUpdate": True}
    s.setdefault("enabledPlugins", {})[c] = True
else:
    s.setdefault("mcpServers", {})[a] = {"serverUrl": b}
open(file, "w").write(json.dumps(s, indent=2) + "\n")
'

# merge_json MODE FILE ARGS...: 0 written, 3 invalid JSON, 4 no JSON parser.
merge_json() {
    local file="$2" status=0
    mkdir -p "${file%/*}"
    if [ -f "$file" ]; then cp "$file" "$file.bak"; fi
    if have node; then
        node -e "$merge_js" "$@" || status=$?
    elif have_python; then
        python3 -c "$merge_py" "$@" || status=$?
    else
        status=4
    fi
    return "$status"
}

done_steps=()
failed_steps=()
next_steps=()

# --- What is installed -----------------------------------------------------------
app_dir() {
    if [ "$os" != "Darwin" ]; then return 1; fi
    if [ -d "/Applications/$1.app" ]; then printf '%s' "/Applications/$1.app"; return 0; fi
    if [ -d "$HOME/Applications/$1.app" ]; then printf '%s' "$HOME/Applications/$1.app"; return 0; fi
    return 1
}

claude_cli="$(command -v claude 2>/dev/null || true)"
claude_app="$(app_dir Claude || true)"

codex_app=""
codex_cli="$(command -v codex 2>/dev/null || true)"
# The Codex app ships its own command line, which is not on PATH. On macOS
# the app is ChatGPT.app (bundle com.openai.codex; earlier builds: Codex.app).
# An older ChatGPT app without Codex has the same name, so a ChatGPT.app
# counts only when it holds that command line.
for app_name in ChatGPT Codex; do
    app_path="$(app_dir "$app_name" || true)"
    [ -n "$app_path" ] || continue
    for app_cli in "$app_path/Contents/Resources/codex-cli/bin/codex" "$app_path/Contents/Resources/codex"; do
        if [ -x "$app_cli" ]; then
            codex_app="$app_path"
            [ -n "$codex_cli" ] || codex_cli="$app_cli"
            break 2
        fi
    done
    if [ "$app_name" = Codex ]; then codex_app="$app_path"; fi
done
# The Linux packages (deb, rpm) install the app in /usr/lib/chatgpt.
if [ -z "$codex_app" ] && [ -x /usr/lib/chatgpt/resources/codex ]; then
    codex_app=/usr/lib/chatgpt
    [ -n "$codex_cli" ] || codex_cli=/usr/lib/chatgpt/resources/codex
fi
# Codex's own install.sh puts the command line in ~/.local/bin and adds it
# to PATH only for shells started afterwards.
if [ -z "$codex_cli" ] && [ -x "${CODEX_INSTALL_DIR:-$HOME/.local/bin}/codex" ]; then
    codex_cli="${CODEX_INSTALL_DIR:-$HOME/.local/bin}/codex"
fi

agy_app="$(app_dir Antigravity || true)"
agy_cli="$(command -v agy 2>/dev/null || true)"
if [ -z "$agy_cli" ] && [ -x "$HOME/.local/bin/agy" ]; then agy_cli="$HOME/.local/bin/agy"; fi

gemini_cli="$(command -v gemini 2>/dev/null || true)"

claude_detail=""
if [ -n "$claude_app" ]; then claude_detail="Claude Desktop"; fi
if [ -n "$claude_cli" ]; then claude_detail="${claude_detail:+$claude_detail, }Claude Code"; fi

display() {
    case "$1" in
        claude) printf 'Claude' ;;
        codex) printf 'Codex' ;;
        antigravity) printf 'Antigravity' ;;
        gemini) printf 'Gemini CLI' ;;
    esac
}

is_found() {
    case "$1" in
        claude) [ -n "$claude_detail" ] ;;
        codex) [ -n "$codex_app$codex_cli" ] ;;
        antigravity) [ -n "$agy_app$agy_cli" ] ;;
        gemini) [ -n "$gemini_cli" ] ;;
        *) return 1 ;;
    esac
}

found=()
found_names=""
printf '\n%s\n' "$(t found_title)"
for client in claude codex antigravity gemini; do
    if is_found "$client"; then
        found+=("$client")
        found_names="${found_names:+$found_names, }$(display "$client")"
        if [ "$client" = "claude" ]; then mark ok "$claude_detail"; else mark ok "$(display "$client")"; fi
    else
        mark none "$(display "$client") - $(t not_found)"
    fi
done
echo

# finish ok|failed|check: the last line and the exit status.
finish() {
    if [ "${WORKIO_NESTED:-0}" != "1" ]; then printf '\nWORKIO_RESULT=%s\n' "$1"; fi
    if [ "$1" = "failed" ]; then exit 1; fi
    exit 0
}

if [ "${WORKIO_CHECK:-0}" = "1" ]; then
    if [ "${WORKIO_NESTED:-0}" != "1" ]; then t check_only; echo; fi
    finish check
fi

# --- Which ones to connect -------------------------------------------------------
# macOS ships bash 3.2, where "${list[@]}" on an empty array is an error
# under set -u; ${list[@]+"${list[@]}"} expands to nothing instead.
chosen=()
if [ -n "${WORKIO_CLIENTS:-}" ]; then
    for client in claude codex antigravity gemini; do
        case ",$WORKIO_CLIENTS," in *",$client,"*) chosen+=("$client") ;; esac
    done
elif [ ${#found[@]} -eq 0 ]; then
    printf '\033[33m%s\033[0m\n\n' "$(t none_found)"
    chosen=(claude)
elif [ ${#found[@]} -eq 1 ] || ! can_ask; then
    chosen=("${found[@]}")
elif ask_yes "$(t ask_all "${#found[@]}" "$found_names")"; then
    chosen=("${found[@]}")
else
    t ask_each_intro >/dev/tty
    echo >/dev/tty
    for client in "${found[@]}"; do
        if ask_yes "  $(t ask_one "$(display "$client")")"; then chosen+=("$client"); fi
    done
    echo
fi

if [ ${#chosen[@]} -eq 0 ]; then
    printf '\033[33m%s\033[0m\n' "$(t none_chosen)"
    finish ok
fi

# --- Claude Code / Claude Desktop -------------------------------------------
# Registering the marketplace in the user settings with autoUpdate is what
# keeps the plugin current: third-party marketplaces do not auto-update by
# default. Claude Desktop's Code tab reads the same settings file, and loads
# the plugin by itself at its next start.
connect_claude() {
    local settings="$HOME/.claude/settings.json" status=0
    merge_json claude "$settings" "$REPOSITORY" "$PLUGIN_NAME" "$PLUGIN_ID" || status=$?

    if [ "$status" -eq 3 ]; then
        failed_steps+=("$(t bad_json Claude "$settings")")
        return 0
    elif [ "$status" -eq 4 ]; then
        next_steps+=("$(t next_manual "$REPOSITORY" "$PLUGIN_NAME")")
    elif [ "$status" -ne 0 ]; then
        failed_steps+=("$(t claude_fail)")
        return 0
    else
        done_steps+=("$(t claude_ok)")
    fi

    # Not required (the settings above are enough), but with the command line
    # the plugin is there at once instead of after the next start.
    if [ -n "$claude_cli" ]; then
        "$claude_cli" plugin marketplace add "$REPOSITORY" >/dev/null 2>&1 || true
        "$claude_cli" plugin install "$PLUGIN_ID" --scope user >/dev/null 2>&1 || true
    fi

    if ! have_git; then next_steps+=("$(t next_git)"); fi
    # There is no Claude Desktop for Linux, only Claude Code.
    if [ "$os" != "Linux" ] && { [ -n "$claude_app" ] || [ -z "$claude_cli" ]; }; then
        next_steps+=("$(t next_desktop "$SERVER_NAME")")
        next_steps+=("$(t next_cowork "$REPOSITORY")")
    fi
    if [ -n "$claude_cli" ] || [ "$os" = "Linux" ]; then next_steps+=("$(t next_claude_cli "$SERVER_NAME")"); fi
}

# --- Codex (app and CLI) --------------------------------------------------------
# Both read the same config.toml. With a command line the marketplace is
# added through it; without one the same entry is appended to the file.
connect_codex() {
    local config="${CODEX_HOME:-$HOME/.codex}/config.toml"
    local header="[marketplaces.$PLUGIN_NAME]"
    registered() { [ -f "$config" ] && grep -qF "$header" "$config" 2>/dev/null; }

    if [ -n "$codex_cli" ]; then "$codex_cli" plugin marketplace add "$REPOSITORY" >/dev/null 2>&1 || true; fi

    if ! registered; then
        mkdir -p "${config%/*}" 2>/dev/null || true
        if [ -f "$config" ]; then cp "$config" "$config.bak" 2>/dev/null || true; fi
        printf '\n%s\nsource_type = "git"\nsource = "%s.git"\n' "$header" "$REPOSITORY_URL" >>"$config" 2>/dev/null || true
    fi

    if ! registered; then failed_steps+=("$(t codex_fail)"); return; fi

    # The command line also installs and enables the plugin, so the user does
    # not have to find it under Plugins. The app then never offers the sign-in
    # it shows when the plugin is installed there: "codex mcp login workio"
    # does it, and the workio-update skill runs it when the user asks for it.
    if [ -n "$codex_cli" ]; then "$codex_cli" plugin add "$PLUGIN_ID" >/dev/null 2>&1 || true; fi

    if grep -qF "[plugins.\"$PLUGIN_ID\"]" "$config" 2>/dev/null; then
        done_steps+=("$(t codex_installed)")
        next_steps+=("$(t next_codex_sign_in)")
    else
        done_steps+=("$(t codex_ok)")
        next_steps+=("$(t next_codex "$PLUGIN_NAME")")
    fi
}

# --- Antigravity ------------------------------------------------------------------
# Its command line installs the whole plugin (skills and server). The app
# does not ship it, so without it the repository is cloned into the folder
# Antigravity loads plugins from; the workio-update skill pulls it later.
# Without Git the repository's archive is unpacked there instead, and a later
# run replaces it. When both fail, only the server is connected, through the
# MCP settings.

# Unpacks the repository's GitHub archive into $2. It is unpacked beside the
# destination first, so a failed download leaves the old copy in place.
unpack_plugin_archive() {
    local url="$1" dest="$2" staging="$2.download" status=1
    command -v tar >/dev/null 2>&1 || return 1
    rm -rf "$staging"
    mkdir -p "$staging" 2>/dev/null || return 1
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" 2>/dev/null | tar -xzf - -C "$staging" --strip-components=1 2>/dev/null && status=0
    elif command -v wget >/dev/null 2>&1; then
        wget -qO- "$url" 2>/dev/null | tar -xzf - -C "$staging" --strip-components=1 2>/dev/null && status=0
    fi
    if [ "$status" -eq 0 ] && [ -f "$staging/plugin.json" ]; then
        rm -rf "$dest" && mv "$staging" "$dest" && return 0
    fi
    rm -rf "$staging"
    return 1
}

connect_antigravity() {
    if [ -n "$agy_cli" ] && "$agy_cli" plugin install "$REPOSITORY_URL" >/dev/null 2>&1; then
        done_steps+=("$(t agy_plugin)")
        next_steps+=("$(t next_agy)")
        return 0
    fi

    local plugin_dir="$HOME/.gemini/config/plugins/$PLUGIN_NAME" placed=1 has_git=1
    command -v git >/dev/null 2>&1 && has_git=0
    mkdir -p "${plugin_dir%/*}" 2>/dev/null
    if [ "$has_git" -eq 0 ] && [ -d "$plugin_dir/.git" ]; then
        git -C "$plugin_dir" pull --ff-only --quiet >/dev/null 2>&1 && placed=0
    elif [ "$has_git" -eq 0 ] && [ ! -e "$plugin_dir" ]; then
        git clone --quiet --depth 1 "$REPOSITORY_URL.git" "$plugin_dir" >/dev/null 2>&1 && placed=0
    fi
    # No Git, a failed pull or clone, or a copy unpacked earlier: the archive
    # replaces the folder.
    if [ "$placed" -ne 0 ]; then
        unpack_plugin_archive "$REPOSITORY_URL/archive/HEAD.tar.gz" "$plugin_dir" && placed=0
    fi
    if [ "$placed" -eq 0 ]; then
        done_steps+=("$(t agy_plugin)")
        next_steps+=("$(t next_agy)")
        return 0
    fi

    local config="$HOME/.gemini/config/mcp_config.json" status=0
    merge_json mcp "$config" "$SERVER_NAME" "$SERVER_URL" || status=$?
    if [ "$status" -eq 0 ]; then
        done_steps+=("$(t agy_server)")
        next_steps+=("$(t next_agy)")
    elif [ "$status" -eq 3 ]; then
        failed_steps+=("$(t bad_json Antigravity "$config")")
    else
        failed_steps+=("$(t agy_fail)")
    fi
}

# --- Gemini CLI ---------------------------------------------------------------
connect_gemini() {
    if [ -z "$gemini_cli" ]; then failed_steps+=("$(t gemini_fail)"); return 0; fi

    # Installing again over an existing extension is an error; it is fine.
    if "$gemini_cli" extensions install "$REPOSITORY_URL" --auto-update --consent >/dev/null 2>&1 ||
        "$gemini_cli" extensions list 2>/dev/null | grep -qF "$PLUGIN_NAME"; then
        done_steps+=("$(t gemini_ok)")
        next_steps+=("$(t next_gemini "$SERVER_NAME")")
    else
        failed_steps+=("$(t gemini_fail)")
    fi
}

for client in "${chosen[@]}"; do
    step "$(t connecting "$(display "$client")")"
    "connect_$client"
done

echo
if [ ${#done_steps[@]} -gt 0 ]; then
    printf '\033[32m%s\033[0m\n' "$(t done_title)"
    for s in "${done_steps[@]}"; do mark ok "$s"; done
fi
if [ ${#failed_steps[@]} -gt 0 ]; then
    printf '\033[31m%s\033[0m\n' "$(t fail_title)"
    for s in "${failed_steps[@]}"; do mark bad "$s"; done
fi
if [ ${#next_steps[@]} -gt 0 ]; then
    printf '\n\033[33m%s\033[0m\n' "$(t next_title)"
    i=0
    for s in "${next_steps[@]}"; do i=$((i + 1)); printf '  %s. %s\n' "$i" "$s"; done
fi

if [ ${#failed_steps[@]} -gt 0 ]; then finish failed; fi
finish ok
