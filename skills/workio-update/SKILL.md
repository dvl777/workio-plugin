---
name: workio-update
description: Check whether the company plugin is up to date and fix connection problems with the Workio server. Use when the user asks to update the plugin, when a tool says the plugin is outdated, or when workio tools are missing or fail with an authorization error.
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
| Gemini CLI | `gemini extensions update workio`, then restart. |
| Cursor | Installed from the team marketplace: updates on its own after a restart; if it does not, ask the administrator to press Refresh for the marketplace. Installed with `/add-plugin`: never updates, and Update or Reinstall do not help; ask the administrator to add the plugin to the team marketplace. |

Run the command yourself when the client lets you; otherwise give the user
exactly one line to paste.

## Connection problems

The server is reached over OAuth: the user signs in once in the browser and
the client keeps the connection.

- **Tools missing or "unauthorized"**: re-authenticate.
  - Claude Code: run `/mcp`, choose `workio`, then "Authenticate".
  - Claude Desktop: Settings → Connectors → workio → Connect.
  - Codex: `codex mcp login workio`.
  - Gemini CLI: `/mcp auth workio`.
  - Cursor: Settings → MCP → workio → Login.
- **"no active subscription" (HTTP 403)**: the account works but has no
  active plan. Tell the user to contact their administrator; do not retry.
- **Signed in with the wrong account**: sign out on the workspace website,
  then authenticate again.
