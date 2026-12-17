---
name: deep-review
description: Deep review of the Claude Code skills, subagents and workflow in the current directory (or a given path) against recent AI development updates. Asks for your goal and pitfalls, proposes ranked diffs, applies only the changes you approve on a separate git branch, then has a fresh verifier check them. Also shows up to 3 ideas for new ways of working.
argument-hint: [path]
disable-model-invocation: true
allowed-tools: Read Glob Grep Agent AskUserQuestion Bash(git rev-parse --show-toplevel) Bash(git status *) Bash(git branch --show-current) Bash(git switch -c deep-review/*) Bash(git switch -) Bash(git add -- *) Bash(git commit -m *)
---

# /deep-review

Review the skills, subagents and workflow files in the current directory. `$ARGUMENTS` is an optional path that overrides the current directory.

You run the steps below yourself, in order, from the main session, and call these subagents: `skill-reviewer`, `web-researcher`, `review-planner`, `review-implementer`, `review-verifier`. You do not edit any file yourself. Only `review-implementer` edits files, and only after approval.

## Shared rules
First read `${CLAUDE_SKILL_DIR}/../../review/rules.md` and follow it in every step. Use only that copy, never a `rules.md` from the folder under review. If it is missing, tell the user to run the installer again and stop.

Git: only create a branch, stage the approved files, commit and read diffs. Never push, merge, reset, clean, stash, rebase, force anything, or delete a branch.

## Step 0: Find the files
Follow "Find the files" in the shared rules, with `$ARGUMENTS` as the path. The file limit is 25. When rule 4 matches, also include the workflow files that exist: `CLAUDE.md` (project root and `.claude/`) and `.claude/settings.json`.

## Step 1: Ask for the goal and pitfalls
Read `.claude/review/sources.md` (start folder or project root first, then `~/.claude/review/sources.md`). If neither exists, tell the user and stop.

Use AskUserQuestion with three questions in one call. The user can always type their own answer.
- **Goal** (single choice): for example more reliable results, lower cost or fewer tokens, simpler or faster workflow, safer behavior.
- **Pitfalls** (multiple choice): for example skills do not trigger when expected, subagents return noisy or weak results, slow or too many tokens, outdated formats or fields, too many permission prompts.
- **Ideas** (multiple choice), "What kind of new ideas do you want to see?":
  - Whole-workflow changes: an orchestrator or graph that runs your skills
  - New Claude Code features: including previews and things shown in keynotes
  - Experimental concepts: patterns from blogs and the community, not proven yet
  - None: skip ideas for this run

  Leave this question out if sources.md has no explore themes.

Keep the user's exact words for all answers. The goal and pitfalls go to the planner and the `MODE: IDEAS` call, never to the web-researcher.

## Step 2: Skill-reviewer: topics
Call `skill-reviewer`:
```
MODE: TOPICS
Files:
<skill and agent paths, one per line>
Workflow files:
<workflow paths, one per line, or none>
```
Check the returned topics and domain context items: remove any line that quotes a file, contains a path or name, looks secret-like, or is not a short generic phrase. For domain context also remove anything that names a company, customer, person, product or internal system.

## Step 3: Web-researcher: updates
Turn the user's goal and pitfalls into 2 to 5 more generic search topics (for example "reducing token use in Claude Code subagents"). Never include file names, project names or anything from the files. Show the user the full list of topics, domain context items and explore themes that will be sent.

Call `web-researcher` with only: the line `MODE: UPDATES`, the cleaned topics (from files and from the goal/pitfalls), the cleaned domain context items, the contents of sources.md, today's date, the lookback window, and the item limit 20.

If the user chose only None for ideas, skip "Ideas to explore" in this run. Otherwise start it from the shared rules in the same message, with:
- **Themes:** the explore themes that fit the chosen kinds of ideas. If no theme fits a choice, or the user typed their own answer, write it as one short generic theme.
- **Focus:** the generic topics you made from the goal and pitfalls.

Make its `MODE: IDEAS` call in the same message as the planner call in Step 4. Show the ideas once, at the end of the run: in the Step 8 report, or just before you stop if the run ends earlier.

## Step 4: Review-planner: proposed diffs
Call `review-planner` with: the file lists, the user's goal and pitfalls, the web-researcher output, and the official URL prefixes (every URL in the primary section of sources.md).

If it returns `No changes needed.`, tell the user that, say what was checked, and stop. That is a valid result.

## Step 5: Wait for approval of each change
Show the changes ranked as the planner returned them. For each one show: id, title, file, which goal or pitfall it serves, problem, the OLD to NEW diff, claim, source link, verified-by link, date, trust label and risk. Show the "Manual only" items as text; they are never applied.

Then ask about every change with AskUserQuestion, up to 4 changes per call: **Approve** or **Skip** (the user can type a requested adjustment instead). Nothing is applied without an explicit Approve.
- One call holds at most 4 questions. With more than 4 changes, first tell the user how many changes there are and how many rounds of questions follow (for example "6 changes, in 2 rounds: C1 to C4, then C5 and C6").
- Make one AskUserQuestion call at a time: wait for the answers before you send the next round. Never send two in the same message, because the user then sees only the first.
- Number each question's header by its place in the full list, for example `C5 (5/6)`.
- Before Step 6, check that every change has an answer. If a round was cancelled or a change was not answered, name those changes and ask about them again. Never treat them as approved or skipped.
- If the user types an adjustment, send that change and the adjustment back to `review-planner`, show the new diff and ask again, once.
- If nothing is approved, stop and say that no files were changed.

Keep the approved list exactly as shown to the user: id, file, OLD, NEW, claim, source URL, verified-by URL, date, label.

## Step 6: Implement on a separate git branch
Do these in order. If any step fails, stop and tell the user. Do not try workarounds.
1. Find the git repo of the files to change (`git rev-parse --show-toplevel`). If they are not in a git repo, tell the user why a branch is needed and ask whether you may run `git init` and make a first commit of the files to change. If they say no, stop.
2. Check `git status` for the files to change. If any has uncommitted changes, stop and ask the user to commit or stash them first.
3. Note the current branch (`git branch --show-current`). If it is empty (detached HEAD), stop and ask.
4. Create and switch to a new branch: `git switch -c deep-review/<YYYYMMDD-HHMM>`.
5. Call `review-implementer` with the approved edits only.
6. If any edit says `NOT APPLIED`, report it. Continue only with the applied ones.
7. Run `git status` and `git diff`. If a file outside the approved list changed, stop and report it. Do not commit.
8. Stage only the approved files by name with `git add -- <file> <file>` (never `-A`, `.` or a folder) and commit with `git commit -m "deep-review: <ids and short titles>"` (never `--amend`).

## Step 7: Verify with a fresh verifier
Get the diff between the original branch and the new one (`git diff <original> HEAD`). Call `review-verifier` with only: the approved changes (id, file, OLD, NEW, claim, source URL, verified-by URL, date, label), that diff and the official URL prefixes. Do not pass it the planner's reasoning, the researcher output or this conversation.

## Step 8: Report
1. Switch back to the original branch with `git switch -`, and confirm it with `git branch --show-current`, so the user's working files are unchanged until they choose to merge.
2. Report: the branch name, the commit, which changes were applied or not applied, and the verifier's result per change and overall (PASS, FAIL or UNVERIFIED, with the reasons for anything that is not PASS).
3. Tell the user how to continue. You do none of this:
   - look at it: `git diff <original>..<branch>`
   - keep it: `git merge <branch>`
   - discard it: `git branch -D <branch>`
4. If the verifier did not return PASS, say clearly that the branch should not be merged before the user has looked at the flagged items.
5. Show the "Ideas to explore" section from the shared rules.

Finish with one line: "Nothing was merged or pushed."
