#!/bin/sh
# Re-apply the "docs/ is local only" policy after merging from upstream.
#
#   git fetch origin && git merge origin/master
#   scripts/keep-docs-local.sh
#
# Upstream tracks docs/; this fork does not publish it.  The files stay on disk
# (they are .gitignore'd) but are dropped from the index again, so the next
# push does not publish the local test notes.
set -eu
cd "$(git rev-parse --show-toplevel)"

if ! git ls-files --error-unmatch docs >/dev/null 2>&1; then
	echo "keep-docs-local: docs/ is already untracked"
	exit 0
fi

git rm -r -q --cached docs
git commit -q -m "chore: keep docs/ local only (exclude from public sync)"
echo "keep-docs-local: docs/ removed from the index (files kept on disk)"
