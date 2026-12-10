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
#   WORKIO_CHECK=1         only show what is there and what is missing; change nothing
#   WORKIO_NO_ADMIN=1      never ask for a password: skip what needs administrator rights
#
# The last line printed is WORKIO_RESULT=ok, failed, declined (the password
# was not given) or check, and the exit status is 0, 1, 2 or 0. The line reads
# the same in every language, for the AI assistant or the script that started this.
# The line below is written by scripts/configure.mjs - do not edit it by hand.

REPOSITORY="dvl777/workio-plugin"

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
        en:absent)        text='not installed' ;;
        de:absent)        text='nicht installiert' ;;
        en:check_only)    text='Check only: nothing was changed.' ;;
        de:check_only)    text='Nur Prüfung: Es wurde nichts geändert.' ;;
        en:would_ask)     text='To install %s, an administrator password is needed once.' ;;
        de:would_ask)     text='Für die Installation von %s wird einmal ein Administratorpasswort benötigt.' ;;
        en:no_admin_skip) text='Skipped, because it needs administrator rights: %s. Ask your administrator to install it.' ;;
        de:no_admin_skip) text='Übersprungen, weil dafür Administratorrechte nötig sind: %s. Bitten Sie Ihren Administrator um die Installation.' ;;
        en:dialog)        text='To install %s, a window will ask for your password once.' ;;
        de:dialog)        text='Für die Installation von %s fragt ein Fenster einmal nach Ihrem Passwort.' ;;
        en:dialog_prompt) text='Workio setup installs %s.' ;;
        de:dialog_prompt) text='Die Workio-Einrichtung installiert %s.' ;;
        en:no_prompt)     text='There is no way to ask for your password here, so %s cannot be installed. Run the setup in a terminal.' ;;
        de:no_prompt)     text='Hier kann nicht nach Ihrem Passwort gefragt werden, deshalb kann %s nicht installiert werden. Führen Sie die Einrichtung in einem Terminal aus.' ;;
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
# Started by an AI assistant or a script there is no terminal to type into.
has_tty() { ( : </dev/tty >/dev/tty ) 2>/dev/null; }

check_only="${WORKIO_CHECK:-0}"
no_admin="${WORKIO_NO_ADMIN:-0}"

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
by_hand=0         # 1 when something is left for the user to install
for tool in git gh node; do
    if present "$tool"; then
        mark ok "$(label "$tool") $(version_of "$tool")"
    elif [ "$os" = "Linux" ] && [ "$tool" = "node" ]; then
        # Linux users are expected to be comfortable with their package
        # manager; only Git is installed automatically.
        mark todo "$(label "$tool") - $(t manual 'https://nodejs.org/en/download')"
        by_hand=1
    elif [ "$os" = "Linux" ] && [ "$tool" = "gh" ]; then
        mark todo "$(label "$tool") - $(t manual 'https://github.com/cli/cli/blob/trunk/docs/install_linux.md')"
        by_hand=1
    else
        if [ "$check_only" = "1" ]; then mark todo "$(label "$tool") - $(t absent)"; else mark todo "$(label "$tool") - $(t missing)"; fi
        missing="$missing$tool "
        missing_names="${missing_names:+$missing_names, }$(label "$tool")"
    fi
done
echo

is_missing() { case "$missing" in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# --- Administrator rights, once -----------------------------------------------------
# Asked for before anything is installed, while the user is still at the
# keyboard, and kept alive in the background: the installs can outlast sudo's
# own five-minute memory. Homebrew needs no password at all.
#
# admin says how root is reached: "" (not needed), root, sudo, dialog (the
# system's own password window on a Mac), pkexec (the same on Linux) or none.
# Without a terminal sudo cannot ask, hence the windows: the password goes to
# the system, never through this script.
admin=""
declined=0
needs_password=""
if [ "$os" = "Darwin" ] && ! have brew; then
    for tool in node gh; do
        if is_missing "$tool"; then needs_password="${needs_password:+$needs_password, }$(label "$tool")"; fi
    done
elif [ "$os" = "Linux" ] && is_missing git; then
    needs_password="Git"
fi

keep_sudo_alive() {
    ( while kill -0 $$ 2>/dev/null; do sudo -n true 2>/dev/null || exit 0; sleep 50; done ) &
    keepalive=$!
}

if [ -n "$needs_password" ] && [ "$check_only" = "1" ]; then
    if [ "$(id -u)" != "0" ] && [ "$no_admin" != "1" ]; then
        printf '\033[33m%s\033[0m\n\n' "$(t would_ask "$needs_password")"
    fi
elif [ -n "$needs_password" ]; then
    if [ "$(id -u)" = "0" ]; then
        admin="root"
    elif have sudo && sudo -n true 2>/dev/null; then
        # No password is asked for (CI, a recent sudo in this terminal).
        admin="sudo"
        keep_sudo_alive
    elif [ "$no_admin" = "1" ]; then
        admin="none"
        printf '\033[33m%s\033[0m\n' "$(t no_admin_skip "$needs_password")"
    elif have sudo && has_tty; then
        printf '\033[33m%s\033[0m\n' "$(t password "$needs_password")"
        if sudo -v; then
            admin="sudo"
            keep_sudo_alive
        else
            admin="none"
            declined=1
            printf '\033[31m%s\033[0m\n' "$(t no_password "$needs_password")"
        fi
    elif [ "$os" = "Darwin" ]; then
        admin="dialog"
        printf '\033[33m%s\033[0m\n' "$(t dialog "$needs_password")"
    elif have pkexec && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        admin="pkexec"
        printf '\033[33m%s\033[0m\n' "$(t dialog "$needs_password")"
    else
        admin="none"
        printf '\033[31m%s\033[0m\n' "$(t no_prompt "$needs_password")"
    fi
    echo
fi

# as_root COMMAND: one shell command line with root rights.
as_root() {
    case "$admin" in
        root) sh -c "$1" ;;
        sudo) sudo sh -c "$1" ;;
        pkexec) pkexec sh -c "$1" ;;
        *) return 1 ;;
    esac
}

# Installs a macOS .pkg. For the password window the packages are only
# collected, so that the window appears once for all of them (macos below).
# The file name comes from a release address and $tmp from mktemp: neither
# holds a quote.
pkg_commands=""
install_pkg() {
    local url="$1" file
    file="$tmp/$(basename "$1")"
    curl -fsSL "$url" -o "$file" || return 1
    if [ "$admin" = "dialog" ]; then
        pkg_commands="${pkg_commands:+$pkg_commands; }/usr/sbin/installer -pkg '$file' -target /"
    else
        as_root "installer -pkg '$file' -target / >/dev/null"
    fi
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
    [ "$admin" != "none" ] || return 0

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

    # The system's password window, once for every package. Closing it
    # without the password is error -128.
    if [ -n "$pkg_commands" ]; then
        local error=""
        error="$(osascript -e "do shell script \"$pkg_commands\" with prompt \"$(t dialog_prompt "$needs_password")\" with administrator privileges" 2>&1 >/dev/null)" || {
            case "$error" in *-128*) declined=1; printf '\033[31m%s\033[0m\n' "$(t no_password "$needs_password")" ;; esac
        }
    fi
}

linux() {
    is_missing git || return 0
    [ "$admin" != "none" ] || return 0
    step "$(t installing 'Git')"
    local status=0
    if have apt-get; then
        as_root 'apt-get update -qq && apt-get install -y -qq git' || status=$?
    elif have dnf; then
        as_root 'dnf install -y -q git' || status=$?
    fi
    # pkexec: 126 is a closed password window, 127 a refused password.
    if [ "$admin" = "pkexec" ] && { [ "$status" = "126" ] || [ "$status" = "127" ]; }; then
        declined=1
        printf '\033[31m%s\033[0m\n' "$(t no_password 'Git')"
    fi
}

# --- Install and show the result --------------------------------------------------
status="ok"
if [ -z "$missing_names" ]; then
    [ "$by_hand" = "1" ] || printf '\033[32m%s\033[0m\n' "$(t all_present)"
elif [ "$check_only" != "1" ]; then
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
    if [ -n "$failed" ]; then
        status="failed"
        if [ "$declined" = "1" ]; then status="declined"; fi
        printf '\n\033[31m%s\033[0m\n' "$(t failed "$failed")"
    fi
fi

# How the run ended, for whoever started it: a line that reads the same in
# every language, and the exit status.
finish() {
    if [ "$check_only" = "1" ]; then
        status="check"
        printf '\n%s\n' "$(t check_only)"
    fi
    printf '\nWORKIO_RESULT=%s\n' "$status"
    case "$status" in
        failed) exit 1 ;;
        declined) exit 2 ;;
        *) exit 0 ;;
    esac
}

# --- Workio plugin -------------------------------------------------------------
[ "${WORKIO_SKIP_PLUGIN:-0}" = "1" ] && finish

if [ "$check_only" != "1" ]; then
    echo
    step "$(t plugin_step)"
fi

# Told that it is one part of this run, install.sh leaves the last line to
# this script and reports through its exit status.
export WORKIO_NESTED=1
plugin_status=0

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
    bash "$here/install.sh" || plugin_status=$?
else
    curl -fsSL "https://raw.githubusercontent.com/$REPOSITORY/main/install/install.sh" | bash || plugin_status=$?
fi
if [ "$plugin_status" != "0" ] && [ "$status" = "ok" ]; then status="failed"; fi

finish
