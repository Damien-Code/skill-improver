#!/usr/bin/env bash
# Installs Skill improver (/quick-scan, /deep-review, 5 subagents, rules.md, sources.md).
#
# Usage:
#   ./install.sh                  install for all your projects  (~/.claude)   [default]
#   ./install.sh --project        install into the current project (./.claude)
#   ./install.sh --dir PATH       install into PATH/.claude
# Options:
#   --force           overwrite changed skill, agent and rules files (a .bak copy is kept)
#   --reset-sources   also overwrite review/sources.md (a .bak copy is kept)
#   --dry-run         show what would happen, write nothing
#   -h, --help        show this help
#
# Existing files you changed are skipped unless you pass --force.
# review/sources.md is yours to edit, so only --reset-sources replaces it.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/claude"
[ -d "$SRC" ] || { echo "Cannot find the kit's claude/ folder next to this script: $SRC" >&2; exit 1; }

TARGET="$HOME/.claude"; FORCE=0; RESET=0; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --personal) TARGET="$HOME/.claude" ;;
    --project) TARGET="$PWD/.claude" ;;
    --dir) shift; [ $# -gt 0 ] || { echo "--dir needs a path" >&2; exit 2; }
           [ -d "$1" ] || { echo "Not a directory: $1" >&2; exit 2; }
           TARGET="$(cd "$1" && pwd)/.claude" ;;
    --force) FORCE=1 ;;
    --reset-sources) RESET=1 ;;
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

FILES="
skills/quick-scan/SKILL.md
skills/deep-review/SKILL.md
agents/skill-reviewer.md
agents/web-researcher.md
agents/review-planner.md
agents/review-implementer.md
agents/review-verifier.md
review/rules.md
review/sources.md
"

echo "Installing to: $TARGET"
[ "$DRY" = 1 ] && echo "(dry run: nothing will be written)"
STAMP="$(date +%Y%m%d-%H%M%S)"
written=0; skipped=0

for rel in $FILES; do
  from="$SRC/$rel"; dest="$TARGET/$rel"
  [ -f "$from" ] || { echo "Missing in kit: $rel" >&2; exit 1; }
  overwrite=$FORCE
  if [ "$rel" = "review/sources.md" ]; then overwrite=$RESET; fi
  if [ -e "$dest" ]; then
    if cmp -s "$from" "$dest"; then echo "  same     $rel"; continue; fi
    if [ "$overwrite" = 0 ]; then
      echo "  SKIPPED  $rel (exists and differs; --force replaces it, sources.md needs --reset-sources)"
      skipped=$((skipped+1)); continue
    fi
    [ "$DRY" = 0 ] && cp "$dest" "$dest.bak.$STAMP"
    echo "  replace  $rel (backup: $rel.bak.$STAMP)"
  else
    echo "  create   $rel"
  fi
  if [ "$DRY" = 0 ]; then
    mkdir -p "$(dirname "$dest")"
    cp "$from" "$dest"; chmod 644 "$dest"
  fi
  written=$((written+1))
done

echo
echo "Done: $written written, $skipped skipped."
echo "Restart Claude Code, then type /quick-scan or /deep-review in any folder with skills or agents."
