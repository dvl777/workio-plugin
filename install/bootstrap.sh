#!/usr/bin/env bash
# Prepares a Mac (or Linux computer) for building sites and apps with AI:
# installs Git, GitHub CLI and Node.js LTS, then installs the Workio plugin for
# every AI client it finds (install.sh).
#
#   curl -fsSL https://raw.githubusercontent.com/<repository>/main/install/bootstrap.sh | bash
#
# Safe to run again: tools that are already installed are skipped.
# Set WORKIO_SKIP_PLUGIN=1 to install the tools only.
# The line below is written by scripts/configure.mjs - do not edit it by hand.

REPOSITORY="example/workio-plugin"

set -euo pipefail

step() { printf '\033[36m-> %s\033[0m\n' "$1"; }
note() { printf '   %s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

installed=()
failed=()
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Installs a macOS .pkg; macOS asks for the user's password once.
install_pkg() {
    local url="$1" file="$tmp/$(basename "$1")"
    curl -fsSL "$url" -o "$file"
    sudo installer -pkg "$file" -target / >/dev/null
}

macos() {
    # Git comes with the Xcode Command Line Tools. Their installer is a
    # system dialog, so start it and wait until the user has clicked Install.
    if ! xcode-select -p >/dev/null 2>&1; then
        step "Installing Git (Xcode Command Line Tools): click \"Install\" in the dialog that opens"
        xcode-select --install >/dev/null 2>&1 || true
        for _ in $(seq 1 180); do
            xcode-select -p >/dev/null 2>&1 && break
            sleep 10
        done
        if xcode-select -p >/dev/null 2>&1; then installed+=("Git"); else failed+=("Git"); fi
    else
        note "Git: already installed"
    fi

    if have brew; then
        for formula in gh node; do
            if have "$formula"; then note "$formula: already installed"; continue; fi
            step "Installing $formula with Homebrew"
            if brew install "$formula"; then installed+=("$formula"); else failed+=("$formula"); fi
        done
        return
    fi

    # No Homebrew: use the official installer packages.
    if ! have node; then
        step "Installing Node.js LTS (enter your Mac password when asked)"
        local version=""
        # The newest release marked LTS. JavaScript for Automation ships with
        # every Mac, so the JSON is parsed properly without extra tools.
        # A failed download only fails Node.js, not the whole script.
        curl -fsSL https://nodejs.org/dist/index.json -o "$tmp/index.json" &&
        version="$(osascript -l JavaScript -e "ObjC.import('Foundation'); JSON.parse(\$.NSString.stringWithContentsOfFileEncodingError('$tmp/index.json', \$.NSUTF8StringEncoding, null).js).find(r => r.lts).version" 2>/dev/null || true)"
        if [ -n "$version" ] && install_pkg "https://nodejs.org/dist/$version/node-$version.pkg"; then
            installed+=("Node.js $version")
        else
            failed+=("Node.js")
        fi
    else
        note "Node.js: already installed"
    fi

    if ! have gh; then
        step "Installing GitHub CLI (enter your Mac password when asked)"
        local url
        url="$(curl -fsSL https://api.github.com/repos/cli/cli/releases/latest | grep -o 'https://[^"]*macOS_universal\.pkg' | head -n1 || true)"
        if [ -n "$url" ] && install_pkg "$url"; then installed+=("GitHub CLI"); else failed+=("GitHub CLI"); fi
    else
        note "GitHub CLI: already installed"
    fi
}

linux() {
    # Linux users are expected to be comfortable with their package manager;
    # only Git is installed automatically.
    if ! have git; then
        step "Installing Git"
        if have apt-get; then sudo apt-get update -qq && sudo apt-get install -y -qq git && installed+=("Git") || failed+=("Git")
        elif have dnf; then sudo dnf install -y -q git && installed+=("Git") || failed+=("Git")
        else failed+=("Git"); fi
    fi
    have node || note "Node.js: install the LTS release from https://nodejs.org/en/download (or your package manager)."
    have gh || note "GitHub CLI: see https://github.com/cli/cli/blob/trunk/docs/install_linux.md"
}

case "$(uname -s)" in
    Darwin) macos ;;
    Linux) linux ;;
    *) echo "Unsupported system: $(uname -s)"; exit 1 ;;
esac

echo
[ ${#installed[@]} -gt 0 ] && printf '\033[32mInstalled: %s\033[0m\n' "$(IFS=,; echo "${installed[*]}")"
[ ${#failed[@]} -gt 0 ] && printf '\033[31mCould not install: %s. Run this again, or ask your administrator.\033[0m\n' "$(IFS=,; echo "${failed[*]}")"

# --- Workio plugin -------------------------------------------------------------
[ "${WORKIO_SKIP_PLUGIN:-0}" = "1" ] && exit 0

echo
step "Installing the Workio plugin for the AI clients on this computer"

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
