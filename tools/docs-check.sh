#!/bin/sh
# The docs guardrails (aa-guardrails). The docs workflow calls this; run it after you commit.
#   sh tools/docs-check.sh [base]      base defaults to origin/main
# 1. the agent guide (CLAUDE.md) stays within its word budget;
# 2. no page is over 2,400 words, about a 10-minute read (vendored skills, CHANGELOG and licence texts excepted);
# 3. the Markdown pages this branch adds or changes pass the prose check. Only those: --diff reads the base, so a
#    page nobody touched is never reported.
set -eu
base=${1:-origin/main}
skills=.agents/skills
node "$skills/aa-context-budget/scripts/context-budget.mjs" --strict
long=$(git ls-files '*.md' | grep -Ev '^\.(agents|claude|goose|kiro|opencode)/|(^|/)(CHANGELOG|LICEN[CS]E)' |
  while read -r f; do n=$(wc -w < "$f"); [ "$n" -le 2400 ] || echo "$f: $n words"; done)
if [ -n "$long" ]; then
  printf '%s\n' "$long" >&2
  echo "pages over 2,400 words: split them" >&2
  exit 1
fi
files=$(git diff --name-only --diff-filter=AM "$base"...HEAD -- '*.md' | grep -v '^\.' || true)
if [ -z "$files" ]; then
  echo "no changed Markdown page to check"
  exit 0
fi
# shellcheck disable=SC2086
node "$skills/aa-plain-language/scripts/prose-check.mjs" --strict --diff "$base" $files
