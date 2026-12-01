#!/usr/bin/env bash
# マージ後にメインの checkout (main) を origin/main に追従させる。使い方は SKILL.md
set -euo pipefail

main=$(git worktree list --porcelain | awk 'NR == 1 { print $2 }')
cd "$main"
echo "main checkout: $main"

branch=$(git branch --show-current)
if [ "$branch" != "main" ]; then
	echo "STOP: メインの checkout が main ではなく '$branch' にいる。切り替えはしない"
	exit 1
fi
if [ -n "$(git status --porcelain)" ]; then
	echo "STOP: メインの checkout に未コミットの変更がある"
	git status --short
	exit 1
fi

before=$(git rev-parse HEAD)
git pull --ff-only --quiet origin main
after=$(git rev-parse HEAD)

if [ "$before" = "$after" ]; then
	echo "already up to date: $(git log -1 --oneline)"
else
	echo "pulled:"
	git log --oneline "$before..$after"
fi

changed=$(git diff --name-only "$before" "$after")

if [ ! -d node_modules ] || grep -qx "pnpm-lock.yaml" <<<"$changed"; then
	echo "running: pnpm install --frozen-lockfile"
	if ! pnpm install --frozen-lockfile; then
		# 中途半端な node_modules を残すと、次の実行で「node_modules がある」と判断して install を飛ばしてしまう
		rm -rf node_modules
		echo "FAILED: pnpm install。node_modules を消したので、次の実行でやり直す"
		exit 1
	fi
else
	echo "skip: pnpm install (pnpm-lock.yaml に変更なし)"
fi
