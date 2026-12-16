---
name: workio
description: How to work with the Workio server (MCP connector "workio"): ready-made skills, prepared commands and guides from Workio's shared catalog, the user's own and their company's. Use at the start of any task, whenever the user asks to build a website, page, app or document, or mentions skills, commands or guides.
---

# Working with Workio

The user is usually not a developer. The Workio server, which this plugin
connects as the MCP server **workio**, serves skills (task instructions),
prepared commands and guides from up to three catalogs: Workio's shared one,
the user's own and, if they work in a company, their company's. Of items with
the same name, the user's own wins, then the company's.

If there are no workio tools (`list_skills` and the others), or they return
an authorization error, the user has not signed in yet. Do not just say the
tools are unavailable, and do not quietly do the task without them: offer to
sign in, and on a yes follow the `workio-update` skill's "Connecting and
connection problems" section (in Codex you start the sign-in yourself). If
they decline, do the task without the Workio skills and say so.

## Before a task

1. Call `list_skills` (pass a short `query` if the task is specific). If a
   skill matches the task, call `get_skill` and follow its SKILL.md. Read
   supporting files with `get_skill_file` only when the instructions refer to
   them.
   - In Claude Code the same skills may also appear as `/workio:<skill>` commands;
     either way is fine.
2. If the user asks for a prepared task ("new landing page", …), call
   `list_commands`, then `get_command` with the arguments, and treat the
   returned text as the user's instructions.
3. Call `list_guides` once per session and read guides that cover the task
   with `get_guide`.
4. If a skill needs scripts or many files, install it locally with the
   `workio-install-skill` skill instead of reading file by file.
5. If the user mentions a project a colleague built, or wants colleagues to
   work on theirs, use the `workio-projects` skill (company project registry).

## How to work with the user

- Do the work yourself. Do not ask the user to run commands, edit files or
  open a terminal; run them yourself and explain the result in plain words.
- Finish what you start. If a step fails, find out why and fix it before
  reporting.
- When you need a decision, ask one clear question and suggest an answer.
- Before installing software, say what and why in one sentence, then use the
  `workio-setup-environment` skill.
- Keep each project in its own folder; never write outside it without asking.
- Show results: open the page or app you built, or tell the user exactly
  where the file is.
