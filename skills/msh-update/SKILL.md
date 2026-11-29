---
name: msh-update
description: Check whether the company plugin is up to date and fix connection problems with the msh workspace server. Use when the user asks to update the plugin, when a tool says the plugin is outdated, or when msh tools are missing or fail with an authorization error.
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
| Claude Code, Claude Desktop | Updates on its own. To update now: `claude plugin marketplace update msh`, then `claude plugin update msh@msh`, then `/reload-plugins` (or restart). |
| Codex | `codex plugin marketplace upgrade msh`, then start a new session. |
| Gemini CLI | `gemini extensions update msh`, then restart. |
| Cursor | Updates from the team marketplace; ask the administrator if it does not. |

Run the command yourself when the client lets you; otherwise give the user
exactly one line to paste.

## Connection problems

The server is reached over OAuth: the user signs in once in the browser and
the client keeps the connection.

- **Tools missing or "unauthorized"**: re-authenticate.
  - Claude Code: run `/mcp`, choose `msh`, then "Authenticate".
  - Claude Desktop: Settings → Connectors → msh → Connect.
  - Codex: `codex mcp login msh`.
  - Gemini CLI: `/mcp auth msh`.
  - Cursor: Settings → MCP → msh → Login.
- **"no active subscription" (HTTP 403)**: the account works but has no
  active plan. Tell the user to contact their administrator; do not retry.
- **Signed in with the wrong account**: sign out on the workspace website,
  then authenticate again.
