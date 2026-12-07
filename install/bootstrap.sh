#!/usr/bin/env bash
# Prepares a Mac (or Linux computer) for building sites and apps with AI:
# shows which of Git, GitHub CLI and Node.js LTS are there, installs the
# missing ones, then connects the Workio plugin to the AI apps it finds
# (install.sh).
#
#   curl -fsSL https://raw.githubusercontent.com/<repository>/main/install/bootstrap.sh | bash
#
# Safe to run again: tools that are already installed are skipped.
#   WORKIO_SKIP_PLUGIN=1   install the tools only
#   WORKIO_LANG=de         language (en, de); default: the system language
#   WORKIO_YES=1           ask nothing
# The line below is written by scripts/configure.mjs - do not edit it by hand.

REPOSITORY="example/workio-plugin"

set -euo pipefail

os="$(uname -s)"

# --- Language -------------------------------------------------------------------
lang="$(printf '%s' "${WORKIO_LANG:-}" | tr '[:upper:]' '[:lower:]')"
if [ "$lang" != "en" ] && [ "$lang" != "de" ]; then
    locale="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
    # Terminal on a Mac does not always export the language; the system
    # setting ("de_DE", "en_DE": language first) is the reliable source.
    if [ "$os" = "Darwin" ]; then locale="$(defaults read -g AppleLocale 2>/dev/null || printf '%s' "$locale")"; fi
    case "$locale" in de*) lang="de" ;; *) lang="en" ;; esac
fi
# install.sh runs next and follows the same choice.
export WORKIO_LANG="$lang"

# t KEY [ARGS...]: the text in the chosen language; %s takes the arguments.
t() {
    local key="$1" text=""
    shift
    case "$lang:$key" in
        en:title)         text='Workio setup' ;;
        de:title)         text='Workio-Einrichtung' ;;
        en:checking)      text='Checking this computer...' ;;
        de:checking)      text='Dieser Computer wird geprüft...' ;;
        en:missing)       text='not installed - will be installed now' ;;
        de:missing)       text='nicht installiert - wird jetzt installiert' ;;
        en:manual)        text='not installed - please install it yourself: %s' ;;
        de:manual)        text='nicht installiert - bitte selbst installieren: %s' ;;
        en:all_present)   text='Everything needed is already installed.' ;;
        de:all_present)   text='Alles Nötige ist bereits installiert.' ;;
        en:password)      text='To install %s, your password is needed once. Type it and press Enter - it stays invisible while you type.' ;;
        de:password)      text='Für die Installation von %s wird einmal Ihr Passwort benötigt. Tippen Sie es ein und drücken Sie die Eingabetaste - beim Tippen bleibt es unsichtbar.' ;;
        en:no_password)   text='The password was not accepted, so %s cannot be installed.' ;;
        de:no_password)   text='Das Passwort wurde nicht akzeptiert, deshalb kann %s nicht installiert werden.' ;;
        en:xcode)         text='Installing Git (Xcode Command Line Tools): click "Install" in the window that opens' ;;
        de:xcode)         text='Git wird installiert (Xcode Command Line Tools): Klicken Sie im erscheinenden Fenster auf "Installieren"' ;;
        en:xcode_wait)    text='Still waiting for the Git installation to finish (%s min so far)...' ;;
        de:xcode_wait)    text='Die Git-Installation läuft noch (bisher %s Min.)...' ;;
        en:installing)    text='Installing %s. This can take a few minutes - please wait...' ;;
        de:installing)    text='%s wird installiert. Das kann einige Minuten dauern - bitte warten...' ;;
        en:installed)     text='installed' ;;
        de:installed)     text='installiert' ;;
        en:not_installed) text='could not be installed' ;;
        de:not_installed) text='konnte nicht installiert werden' ;;
        en:failed)        text='Could not install: %s. Run this again, or ask your administrator.' ;;
        de:failed)        text='Nicht installiert: %s. Führen Sie die Einrichtung erneut aus, oder wenden Sie sich an Ihren Administrator.' ;;
        en:unsupported)   text='Unsupported system: %s' ;;
        de:unsupported)   text='Nicht unterstütztes System: %s' ;;
        en:plugin_step)   text='Connecting Workio to the AI apps on this computer' ;;
        de:plugin_step)   text='Workio wird mit den KI-Apps auf diesem Computer verbunden' ;;
    esac
    # shellcheck disable=SC2059
    printf "$text" "$@"
}

step() { printf '\033[36m-> %s\033[0m\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

# mark ok|todo|bad TEXT: one line of the status list.
mark() {
    local color sign
    case "$1" in
        ok) color=32; sign='ok' ;;
        todo) color=33; sign='--' ;;
        *) color=31; sign='!!' ;;
    esac
    printf '  \033[%sm[%s]\033[0m %s\n' "$color" "$sign" "$2"
}

label() {
    case "$1" in
        git) printf 'Git' ;;
        gh) printf 'GitHub CLI' ;;
        node) printf 'Node.js' ;;
    esac
}

# On a Mac without the Command Line Tools /usr/bin/git is only a stub that
# opens an "install developer tools" dialog, so the tools are what is checked.
present() {
    if [ "$1" = "git" ] && [ "$os" = "Darwin" ]; then
        xcode-select -p >/dev/null 2>&1
    else
        have "$1"
    fi
}

version_of() {
    "$1" --version 2>/dev/null | head -n1 | grep -oE '[0-9]+(\.[0-9]+)+' | head -n1 || true
}

tmp="$(mktemp -d)"
keepalive=""
cleanup() {
    [ -n "$keepalive" ] && kill "$keepalive" 2>/dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT

case "$os" in
    Darwin | Linux) ;;
    *) t unsupported "$os"; echo; exit 1 ;;
esac

# --- What is there ----------------------------------------------------------------
printf '\n\033[1m%s\033[0m\n\n%s\n' "$(t title)" "$(t checking)"

missing=" "       # tools this script installs, as " git gh "
missing_names=""
for tool in git gh node; do
    if present "$tool"; then
        mark ok "$(label "$tool") $(version_of "$tool")"
    elif [ "$os" = "Linux" ] && [ "$tool" = "node" ]; then
        # Linux users are expected to be comfortable with their package
        # manager; only Git is installed automatically.
        mark todo "$(label "$tool") - $(t manual 'https://nodejs.org/en/download')"
    elif [ "$os" = "Linux" ] && [ "$tool" = "gh" ]; then
        mark todo "$(label "$tool") - $(t manual 'https://github.com/cli/cli/blob/trunk/docs/install_linux.md')"
    else
        mark todo "$(label "$tool") - $(t missing)"
        missing="$missing$tool "
        missing_names="${missing_names:+$missing_names, }$(label "$tool")"
    fi
done
echo

is_missing() { case "$missing" in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# --- The password, once -------------------------------------------------------------
# Asked before anything is installed, while the user is still at the keyboard,
# and kept alive in the background: the installs can outlast sudo's own
# five-minute memory. Homebrew needs no password at all.
sudo_cmd=""
sudo_ok=1
needs_password=""
if [ "$os" = "Darwin" ] && ! have brew; then
    for tool in node gh; do
        if is_missing "$tool"; then needs_password="${needs_password:+$needs_password, }$(label "$tool")"; fi
    done
elif [ "$os" = "Linux" ] && is_missing git; then
    needs_password="Git"
fi

if [ -n "$needs_password" ] && [ "$(id -u)" != "0" ]; then
    sudo_cmd="sudo"
    printf '\033[33m%s\033[0m\n' "$(t password "$needs_password")"
    if sudo -v; then
        ( while kill -0 $$ 2>/dev/null; do sudo -n true 2>/dev/null || exit 0; sleep 50; done ) &
        keepalive=$!
    else
        sudo_ok=0
        printf '\033[31m%s\033[0m\n' "$(t no_password "$needs_password")"
    fi
    echo
fi

# Installs a macOS .pkg with the password given above.
install_pkg() {
    local url="$1" file
    file="$tmp/$(basename "$1")"
    curl -fsSL "$url" -o "$file" && sudo installer -pkg "$file" -target / >/dev/null
}

macos() {
    # Git comes with the Xcode Command Line Tools. Their installer is a
    # system dialog, so start it and wait until the user has clicked Install.
    if is_missing git; then
        step "$(t xcode)"
        xcode-select --install >/dev/null 2>&1 || true
        local i
        for i in $(seq 1 180); do
            xcode-select -p >/dev/null 2>&1 && break
            sleep 10
            if [ $((i % 6)) -eq 0 ]; then printf '   %s\n' "$(t xcode_wait $((i / 6)))"; fi
        done
    fi

    if have brew; then
        local formula
        for formula in gh node; do
            is_missing "$formula" || continue
            step "$(t installing "$(label "$formula")")"
            brew install "$formula" || true
        done
        return 0
    fi

    # No Homebrew: use the official installer packages.
    [ "$sudo_ok" = "1" ] || return 0

    if is_missing node; then
        step "$(t installing 'Node.js')"
        local version=""
        # The newest release marked LTS. JavaScript for Automation ships with
        # every Mac, so the JSON is parsed properly without extra tools.
        # A failed download only fails Node.js, not the whole script.
        curl -fsSL https://nodejs.org/dist/index.json -o "$tmp/index.json" &&
        version="$(osascript -l JavaScript -e "ObjC.import('Foundation'); JSON.parse(\$.NSString.stringWithContentsOfFileEncodingError('$tmp/index.json', \$.NSUTF8StringEncoding, null).js).find(r => r.lts).version" 2>/dev/null || true)"
        if [ -n "$version" ]; then install_pkg "https://nodejs.org/dist/$version/node-$version.pkg" || true; fi
    fi

    if is_missing gh; then
        step "$(t installing 'GitHub CLI')"
        local url
        url="$(curl -fsSL https://api.github.com/repos/cli/cli/releases/latest | grep -o 'https://[^"]*macOS_universal\.pkg' | head -n1 || true)"
        if [ -n "$url" ]; then install_pkg "$url" || true; fi
    fi
}

linux() {
    is_missing git || return 0
    [ "$sudo_ok" = "1" ] || return 0
    step "$(t installing 'Git')"
    if have apt-get; then
        { $sudo_cmd apt-get update -qq && $sudo_cmd apt-get install -y -qq git; } || true
    elif have dnf; then
        $sudo_cmd dnf install -y -q git || true
    fi
}

# --- Install and show the result --------------------------------------------------
if [ -z "$missing_names" ]; then
    printf '\033[32m%s\033[0m\n' "$(t all_present)"
else
    if [ "$os" = "Darwin" ]; then macos; else linux; fi
    hash -r

    echo
    failed=""
    for tool in git gh node; do
        is_missing "$tool" || continue
        if present "$tool"; then
            mark ok "$(label "$tool") $(version_of "$tool") - $(t installed)"
        else
            mark bad "$(label "$tool") - $(t not_installed)"
            failed="${failed:+$failed, }$(label "$tool")"
        fi
    done
    if [ -n "$failed" ]; then printf '\n\033[31m%s\033[0m\n' "$(t failed "$failed")"; fi
fi

# --- Workio plugin -------------------------------------------------------------
[ "${WORKIO_SKIP_PLUGIN:-0}" = "1" ] && exit 0

echo
step "$(t plugin_step)"

# Run from a checkout: use the installer next to this file. Run through
# "curl | bash": there is no file, so fetch it from the same repository.
# BASH_SOURCE is empty then, and falling back to $0 ("bash") would point at
# the current directory, which may hold some unrelated install.sh.
source_file="${BASH_SOURCE[0]:-}"
here=""
if [ -n "$source_file" ] && [ -f "$source_file" ]; then
    here="$(cd "$(dirname "$source_file")" && pwd)"
fi
if [ -n "$here" ] && [ -f "$here/install.sh" ]; then
    bash "$here/install.sh"
else
    curl -fsSL "https://raw.githubusercontent.com/$REPOSITORY/main/install/install.sh" | bash
fi
