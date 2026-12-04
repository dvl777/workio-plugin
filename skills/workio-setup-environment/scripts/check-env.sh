#!/usr/bin/env bash
# Reports which development tools are installed, as JSON.
# Usage: bash check-env.sh

tool() {
    local name="$1" cmd="$2"
    shift 2
    local path version
    path="$(command -v "$cmd" 2>/dev/null)"

    if [ -z "$path" ]; then
        printf '  "%s": {"found": false, "version": null, "path": null}' "$name"
        return
    fi

    version="$("$path" "$@" 2>/dev/null | head -n 1 | tr -d '"\\')"
    printf '  "%s": {"found": true, "version": "%s", "path": "%s"}' "$name" "$version" "$path"
}

case "$(uname -s)" in
    Darwin) os="macos" ;;
    Linux) os="linux" ;;
    *) os="other" ;;
esac

# On macOS, /usr/bin/git is a stub that opens the installer when the Command
# Line Tools are missing, so check for them explicitly.
clt=false
if [ "$os" = "macos" ] && xcode-select -p >/dev/null 2>&1; then
    clt=true
fi

echo "{"
printf '  "os": "%s",\n' "$os"
printf '  "xcode_command_line_tools": %s,\n' "$clt"
tool brew brew --version; echo ","
tool node node --version; echo ","
tool npm npm --version; echo ","
if [ "$os" = "macos" ] && [ "$clt" = false ]; then
    printf '  "git": {"found": false, "version": null, "path": null}'
else
    tool git git --version
fi
echo ","
tool gh gh --version; echo ","
tool python python3 --version; echo ","
tool uv uv --version; echo ","
tool docker docker --version; echo
echo "}"
