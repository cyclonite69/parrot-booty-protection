#!/usr/bin/env bash
# Changes made by hyperi0n & CODEX
# Changes made by hyperi0n & Copilot
#Code assessed and modified by hyperi0n & CODEX
# Sync selected documentation from this checkout to its GitHub wiki checkout.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
WIKI_DIR="${1:-${REPO_DIR}.wiki}"

[[ -d "$WIKI_DIR/.git" ]] || { echo "Wiki checkout not found: $WIKI_DIR" >&2; exit 1; }
git -C "$WIKI_DIR" rev-parse --show-toplevel >/dev/null
[[ -z "$(git -C "$WIKI_DIR" status --porcelain --untracked-files=all)" ]] || {
    echo "Wiki checkout has local changes; commit or stash them before syncing" >&2
    exit 1
}

declare -a sources=(
    "docs/REPORTING_SYSTEM.md:Reporting-System.md"
    "docs/SECURITY_AUDIT.md:Security-Audit.md"
    "docs/PROJECT_COMPLETE.md:Architecture.md"
)

for entry in "${sources[@]}"; do
    src="${entry%%:*}"
    dest="${entry#*:}"
    [[ -f "$REPO_DIR/$src" ]] || { echo "Required source document missing: $src" >&2; exit 1; }
    install -m 0644 "$REPO_DIR/$src" "$WIKI_DIR/$dest"
done

git -C "$WIKI_DIR" add -- Reporting-System.md Security-Audit.md Architecture.md
if git -C "$WIKI_DIR" diff --cached --quiet; then
    echo "Wiki is already up to date"
    exit 0
fi

branch="$(git -C "$WIKI_DIR" symbolic-ref --quiet --short HEAD)" || {
    echo "Wiki checkout is detached; refusing to commit" >&2
    exit 1
}
git -C "$WIKI_DIR" commit -m "docs: Sync from main repository docs/"
git -C "$WIKI_DIR" push --set-upstream origin "$branch"
echo "Wiki updated on branch $branch"
