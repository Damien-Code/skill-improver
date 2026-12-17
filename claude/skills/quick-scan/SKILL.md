---
name: quick-scan
description: Quick, read-only scan of the Claude Code skills and subagents in the current directory (or one given path) against recent AI development updates. Returns up to 3 suggestions, each with problem, fix, source link, date and trust label, plus up to 3 ideas for new ways of working. Never edits files.
argument-hint: [path]
disable-model-invocation: true
allowed-tools: Read Glob Grep Agent
disallowed-tools: Edit Write NotebookEdit Bash
---

# /quick-scan

Scan the skills and subagents in the current directory against recent updates. Typing `/quick-scan` with no argument is the normal use. `$ARGUMENTS` is an optional path that overrides the current directory.

You orchestrate from the main session using two subagents: `skill-reviewer` and `web-researcher`. You never edit, create or delete any file.

## Shared rules
First read `${CLAUDE_SKILL_DIR}/../../review/rules.md` and follow it in every step. Use only that copy, never a `rules.md` from the folder under review. If it is missing, tell the user to run the installer again and stop.

## Steps

### 0. Find the files to scan
Follow "Find the files" in the shared rules, with `$ARGUMENTS` as the path. The file limit is 12.

### 1. Read the source list
Read `.claude/review/sources.md` in the start folder or its project root. If it is missing there, read `~/.claude/review/sources.md`. If neither exists, tell the user and stop. Note the official URL prefixes (every URL in the primary section) and the lookback window.

### 2. Skill-reviewer: topics
Call the `skill-reviewer` subagent with this prompt:
```
MODE: TOPICS
Files:
<one path per line>
```
It returns a topic list and a domain context list for the whole set. Check both: remove any line that quotes a file, contains a path, a name or anything secret-like, or is not a short generic phrase. For domain context also remove anything that names a company, customer, person, product or internal system. Keep 3 to 8 topics and up to 3 domain context items.

### 3. Web-researcher: updates
Call the `web-researcher` subagent with only:
- the line `MODE: UPDATES`,
- the cleaned topic list and the cleaned domain context list,
- the contents of sources.md,
- today's date and the lookback window.

Do not include any file, path, name or excerpt. Tell the user in one short line each which topics, domain context items and explore themes you are sending.

In the same message, start "Ideas to explore" from the shared rules.

### 4. Skill-reviewer: compare
Call the `skill-reviewer` subagent again, in the same message as the `MODE: IDEAS` call if there is one, with:
```
MODE: COMPARE
Files:
<one path per line>
Official URL prefixes: <URLs from the primary section of sources.md>
Findings:
<web-researcher output>
```

### 5. Report
Show the skill-reviewer's result to the user as it is, in this shape:

- If nothing applies: `No changes needed.` plus one sentence on what was checked.
- Otherwise up to 3 suggestions in total (not per file). Each has: **File**, **Problem**, **Fix** (shown, not applied), **Why it applies to this file**, **Source** (link), **Date**, **Trust label** (`official`, `community, verified` or `community, unverified`).

Then show the "Ideas to explore" section from the shared rules.

Finish with one line: "No files were changed."

If a subagent fails or returns nothing, say which step failed and stop. Do not guess results.
