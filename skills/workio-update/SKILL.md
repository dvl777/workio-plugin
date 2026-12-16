---
name: workio-update
description: Check whether the Workio plugin is up to date, connect the Workio server and fix connection problems. Use when the user asks to update the plugin, to connect Workio or sign in to it, when a tool says the plugin is outdated, or when workio tools are missing or fail with an authorization error.
---

# Plugin updates and connection problems

## Is the plugin current?

1. Read the installed version from the `VERSION` file in the plugin folder
   (the folder that contains this skill's `skills/` directory).
2. Call the `get_plugin_info` tool with `installed_version` set to it.
3. If `update_required` is true, tell the user before doing anything else;
   if only `update_available` is true, mention it at the end of the task.

## Updating, by client

| Client | How |
|---|---|
| Claude Code, Claude Desktop | Updates on its own. To update now: `claude plugin marketplace update workio`, then `claude plugin update workio@workio`, then `/reload-plugins` (or restart). |
| Codex | Updates on its own when Codex starts. To update now: `codex plugin marketplace upgrade workio`, then start a new session. If it says "already up to date" but the version is still old, an earlier update was interrupted: open `/plugins` (this reinstalls the plugin), then start a new session. |
| Antigravity | The plugin folder is `~/.gemini/config/plugins/workio`, and Antigravity does not update it. If it contains `.git`: `git -C ~/.gemini/config/plugins/workio pull --ff-only`. Otherwise, if the `agy` command exists: `agy plugin install https://github.com/dvl777/workio-plugin`. Otherwise run the installer for Antigravity alone, which replaces the folder: `$env:WORKIO_YES='1'; $env:WORKIO_CLIENTS='antigravity'; irm https://workio.qwe.sh/install.ps1 | iex` on Windows, `curl -fsSL https://workio.qwe.sh/install.sh | WORKIO_YES=1 WORKIO_CLIENTS=antigravity bash` on macOS and Linux. Then restart Antigravity. |
| Gemini CLI | `gemini extensions update workio`, then restart. |
| Cursor | Installed from the team marketplace: updates on its own after a restart; if it does not, ask the administrator to press Refresh for the marketplace. Installed with `/add-plugin`: never updates, and Update or Reinstall do not help; ask the administrator to add the plugin to the team marketplace. |

Run the command yourself when the client lets you; otherwise give the user
exactly one line to paste.

## Connecting and connection problems

The server is reached over OAuth: the user signs in once in the browser and
the client keeps the connection. When the user asks to connect Workio, or the
workio tools are missing or say "unauthorized", sign them in:

- **Codex** (app and CLI): run the sign-in yourself. It opens the browser
  and waits until the user has signed in, so tell them first that a browser
  window will open, and give the command a timeout of at least five minutes.
  - Windows (PowerShell):
    ```powershell
    $cli = if ($env:CODEX_CLI_PATH) { $env:CODEX_CLI_PATH } else { 'codex' }
    $store = @(); if (Get-CimInstance Win32_Process -Filter "Name='codex.exe'" | Where-Object { $_.CommandLine -match 'app-server' -and $_.CommandLine -match 'features\.secret_auth_storage=true' }) { $store = '-c', 'features.secret_auth_storage=true' }
    & $cli @store mcp login workio
    ```
  - macOS and Linux:
    ```sh
    store=; ps -ax -o command= | grep '[a]pp-server' | grep -q 'features[.]secret_auth_storage=true' && store='-c features.secret_auth_storage=true'
    "${CODEX_CLI_PATH:-codex}" $store mcp login workio
    ```

  The first lines find out where the running Codex app keeps sign-ins: the
  app starts its engine with `features.secret_auth_storage=true` for some
  accounts, and a sign-in saved without that setting is one the app does
  not see, so it still says "not logged in". If you cannot list processes,
  ask for permission to run the commands outside the sandbox.

  The Codex app's own command line is not on PATH; `CODEX_CLI_PATH` points
  to it. If that is empty and `codex` is not found, use the app's copy:
  `/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex` on
  macOS (the Codex app is called ChatGPT there; also look in
  `~/Applications`), `/usr/lib/chatgpt/resources/codex` on Linux, or
  `~/.local/bin/codex`. If the sandbox blocks the command (network or the local callback),
  ask for permission to run it outside the sandbox. "Successfully logged in"
  means done: the tools appear in a new chat, not in this one, so tell the
  user to start a new chat. "No MCP server named 'workio'" means the plugin
  is not installed or out of date: update it (above), then try again.
- **Claude Code**: the user types `/mcp`, chooses `workio`, then
  "Authenticate". You cannot do this for them.
- **Claude Desktop**: Settings → Connectors → workio → Connect.
- **Gemini CLI**: the user types `/mcp auth workio`.
- **Antigravity**: the user opens Plugins → Installed → Workio → Accounts
  and clicks "Sign in". After the sign-in the browser shows a code, which
  they paste into the field there and press "Submit". You cannot do this for
  them. The MCP tab shows connection errors.
- **Cursor**: Settings → MCP → workio → Login.

Other problems:

- **"no active subscription" (HTTP 403)**: the account works but has no
  active plan. Tell the user to contact their administrator; do not retry.
- **Signed in with the wrong account**: sign out on the Workio website,
  then authenticate again.
