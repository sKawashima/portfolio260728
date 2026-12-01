#!/usr/bin/env bash
# マージ後にメインの checkout (main) を origin/main に追従させる。使い方は SKILL.md
set -euo pipefail

# パスに空白があっても切れないように、行の 10 文字目以降をそのまま取る
main=$(git worktree list --porcelain | awk 'NR == 1 { print substr($0, 10) }')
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

# pnpm install が失敗した印。pull 済みだと次の実行では差分が出ないので、印でやり直しを判断する
# (失敗しても node_modules は消さない。一時的なネットワークの失敗で、動いている dev サーバーなどを壊さないため)
install_pending="$(git rev-parse --git-common-dir)/sync-main-install-pending"
if [ ! -d node_modules ] || [ -e "$install_pending" ] || grep -qx "pnpm-lock.yaml" <<<"$changed"; then
	echo "running: pnpm install --frozen-lockfile"
	if ! pnpm install --frozen-lockfile; then
		touch "$install_pending"
		echo "FAILED: pnpm install。次の実行でやり直す"
		exit 1
	fi
	rm -f "$install_pending"
else
	echo "skip: pnpm install (pnpm-lock.yaml に変更なし)"
fi
