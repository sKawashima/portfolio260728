#!/usr/bin/env bash
# マージ済み / 使っていない worktree と、消えた worktree の残骸を片付ける。使い方と条件は SKILL.md
# --dry-run で、消すものと残すものを表示するだけにする
set -euo pipefail

dry_run=false
[ "${1:-}" = "--dry-run" ] && dry_run=true

main=$(git worktree list --porcelain | awk 'NR == 1 { print $2 }')
current=$(git rev-parse --show-toplevel)
cd "$main"
git fetch --prune --quiet origin

# cwd が dir の中にあるプロセスの PID (dir 自身を含む)
pids_in() {
	lsof -a -d cwd -F pn 2>/dev/null | awk -v dir="$1" '
		/^p/ { pid = substr($0, 2) }
		/^n/ { path = substr($0, 2); if (path == dir || index(path, dir "/") == 1) print pid }
	' | sort -u
}

run() {
	if $dry_run; then echo "  (dry-run) $*"; else "$@"; fi
}

echo "== worktree"
registered=$(git worktree list --porcelain | awk '/^worktree / { print substr($0, 10) }')
while IFS= read -r path; do
	[ "$path" = "$main" ] && continue
	branch=$(git worktree list --porcelain | awk -v p="$path" '
		/^worktree / { cur = substr($0, 10) }
		/^branch / && cur == p { sub("refs/heads/", "", $2); print $2 }
	')
	label="$path [${branch:-detached}]"

	if [ "$path" = "$current" ]; then
		echo "keep: $label — このセッションの worktree"
		continue
	fi
	if [ ! -d "$path" ]; then
		echo "prune: $label — フォルダが無い"
		continue
	fi
	pids=$(pids_in "$path")
	if [ -n "$pids" ]; then
		echo "keep: $label — 中でプロセスが動いている: $(echo $pids | tr '\n' ' ')"
		continue
	fi
	if [ -n "$(git -C "$path" status --porcelain)" ]; then
		echo "keep: $label — 未コミットの変更がある"
		continue
	fi
	if [ -z "$branch" ]; then
		echo "keep: $label — detached HEAD"
		continue
	fi
	unpushed=$(git rev-list --count "$branch" --not --remotes)
	if [ "$unpushed" != "0" ]; then
		echo "keep: $label — push していないコミットが $unpushed 件ある"
		continue
	fi

	reason=""
	if git merge-base --is-ancestor "$branch" origin/main; then
		if [ "$(git rev-list --count "origin/main..$branch")" = "0" ] &&
			[ -z "$(gh pr list --head "$branch" --state merged --json number --jq '.[].number' 2>/dev/null)" ]; then
			reason="main から進んでいない (使っていない)"
		else
			reason="main にマージ済み"
		fi
	elif [ -n "$(gh pr list --head "$branch" --state merged --json number --jq '.[].number' 2>/dev/null)" ]; then
		reason="PR がマージ済み"
	fi
	if [ -z "$reason" ]; then
		echo "keep: $label — マージされていない"
		continue
	fi

	# lock されている、後から ignore されていないファイルが増えたなどで消せないときは、残して次へ進む
	if ! run git worktree remove "$path"; then
		echo "keep: $label — git worktree remove に失敗した"
		continue
	fi
	echo "remove: $label — $reason"
	run git branch -D "$branch"
done <<<"$registered"
run git worktree prune

# git worktree として登録されていないフォルダ (消えた worktree の残骸)。
# 古い astro dev などが cwd を握ったまま動き続け、フォルダを作り直していることがある
echo "== 残骸 (.worktrees / .claude/worktrees 配下の未登録フォルダ)"
registered=$(git worktree list --porcelain | awk '/^worktree / { print substr($0, 10) }')
found=false
# worktree の置き場所は 2 つ: .worktrees/<種類>/<名前> と、Claude Code が作る .claude/worktrees/<名前>
for dir in "$main"/.worktrees/*/*/ "$main"/.claude/worktrees/*/; do
	[ -d "$dir" ] || continue
	dir=${dir%/}
	grep -qxF "$dir" <<<"$registered" && continue
	# 登録済みの worktree を中に含むフォルダ (.claude/worktrees/docs/design-system の docs など) は残骸ではない。
	# その中にある別の残骸は見ない (入れ子の置き方は想定していない。壊さないことだけ守る)
	if awk -v d="$dir/" 'index($0, d) == 1 { found = 1 } END { exit !found }' <<<"$registered"; then
		continue
	fi
	found=true
	# 手で置いた別のリポジトリかもしれないので消さない
	# 名前にグロブの文字が入っていても、隠しフォルダでも、3 段下までの .git を拾う
	if [ -n "$(find "$dir" -maxdepth 3 -name .git -print -quit 2>/dev/null)" ]; then
		echo "keep: $dir — 未登録だが、中に .git がある (別のリポジトリの可能性)"
		continue
	fi
	pids=$(pids_in "$dir")
	if [ -n "$pids" ]; then
		for pid in $pids; do
			echo "stop: pid $pid ($(ps -o comm= -p "$pid" 2>/dev/null || true)) — cwd が $dir"
		done
		# 一覧を取ってから kill するまでに終わったプロセスがあっても止まらない (下の再確認で判断する)
		run kill -TERM $pids || true
		if ! $dry_run; then
			for _ in 1 2 3 4 5 6 7 8 9 10; do
				[ -z "$(pids_in "$dir")" ] && break
				sleep 1
			done
			left=$(pids_in "$dir")
			if [ -n "$left" ]; then
				echo "keep: $dir — SIGTERM で止まらないプロセスがある: $(echo $left | tr '\n' ' ')"
				continue
			fi
		fi
	fi
	echo "remove: $dir"
	run rm -rf "$dir"
done
$found || echo "なし"
