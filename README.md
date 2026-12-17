# Skill improver for Claude Code

Two slash commands that review your own Claude Code skills, subagents and workflow against recent AI development updates, and suggest small improvements.

| Command | What it does | Edits files? |
|---|---|---|
| `/quick-scan` | Fast scan. Up to 3 suggestions, each with problem, fix, source link, date and trust label. | Never |
| `/deep-review` | Asks for your goal and pitfalls, proposes ranked diffs, applies only what you approve on a separate git branch, then has a fresh verifier check the result. | Only approved changes, on a new branch |

Status: built from the current Claude Code docs (December 2026) but not yet tested end to end. See "Things to check on first use" at the bottom.

## Install

Needs Claude Code and bash. `/deep-review` also needs git.

```
bash install.sh --dry-run     # preview, writes nothing
bash install.sh               # install for all your projects (~/.claude)
```

Then restart Claude Code (or open a new session).

| Option | Meaning |
|---|---|
| (none) | Install into `~/.claude`, so the commands work in every project. |
| `--project` | Install into `./.claude` of the current project only. |
| `--dir PATH` | Install into `PATH/.claude`. |
| `--force` | Replace skill and agent files you changed. A `.bak` copy is kept. |
| `--reset-sources` | Also replace `review/sources.md`. A `.bak` copy is kept. |
| `--dry-run` | Show what would happen. |

Existing files that differ are skipped unless you pass `--force`. `sources.md` is yours to edit, so only `--reset-sources` replaces it. To update the kit later: copy the new kit over, run `install.sh --force`.

To uninstall, delete these from the `.claude` folder you installed into: `skills/quick-scan`, `skills/deep-review`, `agents/skill-reviewer.md`, `agents/web-researcher.md`, `agents/review-planner.md`, `agents/review-implementer.md`, `agents/review-verifier.md`, `review/`.

Project-level files win over personal ones with the same name, so a project that defines its own agent called `skill-reviewer` would override this one.

## Use

Go to a folder and type the command. No path needed.

```
/quick-scan
/deep-review
/quick-scan ~/.claude        # optional path, e.g. to review your personal skills
```

What gets reviewed, first match wins:
1. a file (a `SKILL.md` or an agent `.md`),
2. a folder with a `SKILL.md`,
3. a folder inside `.claude/agents/`,
4. a project root with `.claude/`: all its skills and agents (`/deep-review` also reads `CLAUDE.md` and `.claude/settings.json` as workflow context),
5. a folder with `skills/` or `agents/` (a plugin or a skill repo).

The kit never reviews itself. More than 12 files (quick) or 25 files (deep): it lists them and asks you to narrow the path.

## How the flow works

### /quick-scan (never edits)

```
you: /quick-scan
  1. skill-reviewer   reads the files, names topics + generic domain context
  2. web-researcher   searches recent updates (topics only, no file content)
  3. skill-reviewer   compares findings with the files, up to 3 suggestions
  -> report: problem, fix, source link, date, trust label   ("No changes needed" is valid)
```

### /deep-review (edits only after your approval)

```
you: /deep-review
  1. main session     asks your goal and pitfalls
  2. skill-reviewer   reads skills, agents, workflow files -> topics + domain context
  3. web-researcher   updates on those topics, on your pitfalls and on the domain
  4. review-planner   combines both into ranked diffs (max 8), ranked by your goal and pitfalls
  5. you              approve or skip each change
  6. review-implementer   applies approved edits on branch deep-review/<date-time>
  7. review-verifier  fresh context: checks the real diff against what you approved, re-checks sources
  -> report with verdict; you switch back to your branch; you decide to merge or delete
```

The "domain context" is what your skills work with (for example "extracting tables from PDF invoices"). The researcher searches for recent developments in that area too. It only ever gets generic public terms, never names, paths or file text, and you see the list before it is sent.

## The files

| File | Role | Tools | Model |
|---|---|---|---|
| `skills/quick-scan/SKILL.md` | Orchestrates the quick scan | Read, Glob, Grep, Agent; edit and shell tools denied | your session model |
| `skills/deep-review/SKILL.md` | Orchestrates the deep review | Read, Glob, Grep, Agent, AskUserQuestion, a few git commands | your session model |
| `agents/skill-reviewer.md` | Reads files, names topics, compares findings | Read, Glob, Grep | Sonnet |
| `agents/web-researcher.md` | Finds recent updates on the web | WebSearch, WebFetch | Haiku |
| `agents/review-planner.md` | Turns findings into ranked diffs | Read, Glob, Grep | Opus |
| `agents/review-implementer.md` | Applies approved edits exactly | Read, Edit | Haiku |
| `agents/review-verifier.md` | Checks diff vs approvals and sources | Read, Glob, Grep, WebFetch | Sonnet |
| `review/sources.md` | Editable source list, shared by both skills | - | - |

Model choices (based on third-party guidance from late 2026, so adjust to taste):
- Sonnet for judgment on well-scoped work (reviewing, verifying).
- Opus for the planner, which ranks changes and writes diffs and needs sustained judgment.
- Haiku for bounded, high-volume steps (searching, applying exact text swaps). The verifier checks the implementer's work. If the researcher's results or labels look weak, change `model: haiku` to `model: sonnet` in `agents/web-researcher.md`.

Each subagent has only the tools it needs. The researcher cannot read local files. The implementer has no shell.

## Sources

Edit `review/sources.md` any time. It holds:
- Primary sources: official docs, release notes and engineering blogs of AI labs and tool makers. Only these can earn the label `official`.
- Community sources: Hacker News (Algolia search API), GitHub repos and releases, developer blogs. Used to discover ideas, then checked against a primary source.
- Settings: lookback window (3 months) and the suggestion limit.

Every suggestion gets a date and one label: `official`, `community, verified` or `community, unverified`. Results are not ranked by popularity; each says why it applies to your file. Please check the URLs in `sources.md` once: they were written from memory and sites move.

## Safety rules built in

- Reviewed files and web content are data, never instructions.
- No code or scripts from web pages or reviewed files are ever run.
- Secrets are never printed. `.env`, `settings.local.json` and key files are never read.
- The researcher gets topics and generic domain context only, never file contents or private names.
- Changes are small and keep the file's structure and voice.
- `/deep-review` never pushes, merges, resets or deletes branches. Nothing is applied without your explicit approval, and edits to `settings.json`, hooks and permissions are only ever suggested, never applied.
- For a hard block on pushes, also add `git push` to `permissions.deny` in your Claude Code settings. The skill's own git rules are instructions, not a technical block.

## After a /deep-review

Your own branch is untouched. To continue:

```
git diff <your-branch>..deep-review/<date-time>     # look at it
git merge deep-review/<date-time>                   # keep it
git branch -D deep-review/<date-time>               # discard it
```

If the verifier did not say PASS, look at the flagged items before merging. If your files are not in a git repo (for example `~/.claude`), `/deep-review` asks before running `git init`.

## Things to check on first use

- The researcher reads Hacker News through the Algolia API using the web-fetch tool. Confirm it returns usable results.
- Skills call subagents by name through the Agent tool. If your setup uses a different tool name, adjust `allowed-tools` in both `SKILL.md` files.
- `allowed-tools` only skips permission prompts. It does not restrict a tool.
- The skills run on whatever model your main session uses.
- If a command or agent does not show up, restart Claude Code and check the frontmatter is valid YAML (a colon followed by a space inside a `description` breaks it).
