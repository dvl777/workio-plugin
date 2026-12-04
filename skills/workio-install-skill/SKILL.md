---
name: workio-install-skill
description: Install a company skill from the workspace server onto this computer, so its scripts and files can be used directly. Use when a skill from list_skills contains scripts or many files, or when the user asks to install or update a company skill locally.
---

# Installing a company skill locally

Skills are served by the workio MCP server. Most can be followed by reading
them with `get_skill`. Install a skill locally when it has scripts, templates
or assets that must exist as files.

## Steps

1. Call `get_skill` with the skill name. Note `revision` and `archive_url`
   (the link expires after a few minutes; call `get_skill` again if it did).
2. Pick the target folder for the client you are running in:

   | Client | Folder |
   |---|---|
   | Claude Code / Claude Desktop (Code) | `~/.claude/skills/<name>/` |
   | Codex, Gemini CLI, Cursor, other clients reading `.agents` | `~/.agents/skills/<name>/` |

3. Download and unpack. The archive contains one folder named after the
   skill, so unpack into the parent folder:

   Windows (PowerShell):
   ```powershell
   $dir = "$HOME\.claude\skills"   # or "$HOME\.agents\skills"
   New-Item -ItemType Directory -Force $dir | Out-Null
   Invoke-WebRequest -Uri "<archive_url>" -OutFile "$env:TEMP\skill.zip"
   if (Test-Path "$dir\<name>") { Remove-Item -Recurse -Force "$dir\<name>" }
   Expand-Archive -Path "$env:TEMP\skill.zip" -DestinationPath $dir -Force
   ```

   macOS / Linux:
   ```bash
   dir="$HOME/.claude/skills"   # or "$HOME/.agents/skills"
   mkdir -p "$dir"
   curl -fsSL "<archive_url>" -o /tmp/skill.zip
   rm -rf "$dir/<name>"
   unzip -q -o /tmp/skill.zip -d "$dir"
   ```

4. Write the revision next to it so updates can be detected:
   `<dir>/<name>/.workio-revision` containing the revision number.
5. Tell the user the skill is installed. A new session may be needed before
   the client lists it.

## Updating

Compare `.workio-revision` with the `revision` from `get_skill`. If the server
has a newer revision, repeat the steps above. Never edit installed company
skills by hand: changes are overwritten on the next update.
