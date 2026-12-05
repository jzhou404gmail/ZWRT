#!/bin/sh
# Guarded push to the personal fork (jzhou404gmail/ZWRT).
#
#   scripts/sync-fork.sh [remote] [branch]
#
# Runs the personal-info guard over the tracked tree, refuses to publish the
# denylist or the local-only docs/, then pushes.  Use FORCE=1 after a history
# rewrite (the lease cannot be established for rewritten refs).
set -eu
cd "$(git rev-parse --show-toplevel)"

remote="${1:-fork}"
branch="${2:-master}"

python3 scripts/check-personal-info.py --all

if git ls-files --error-unmatch .personal-denylist >/dev/null 2>&1; then
	echo "sync-fork: refusing: .personal-denylist is tracked" >&2
	exit 1
fi

if git ls-files --error-unmatch docs >/dev/null 2>&1; then
	echo "sync-fork: refusing: docs/ is tracked, run scripts/keep-docs-local.sh first" >&2
	exit 1
fi

if [ "${FORCE:-0}" = "1" ]; then
	git push --force "$remote" "$branch"
else
	git push --force-with-lease "$remote" "$branch"
fi
