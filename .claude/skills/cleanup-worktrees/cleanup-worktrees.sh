#!/usr/bin/env bash
# マージ済み / 使っていない worktree と、消えた worktree の残骸を片付ける。使い方と条件は SKILL.md
# --dry-run で、消すものと残すものを表示するだけにする
set -euo pipefail

dry_run=false
[ "${1:-}" = "--dry-run" ] && dry_run=true

# パスに空白があっても切れないように、行の 10 文字目以降をそのまま取る
main=$(git worktree list --porcelain | awk 'NR == 1 { print substr($0, 10) }')
current=$(git rev-parse --show-toplevel)
# 呼び出したセッションの cwd。残骸のフォルダの中から呼ばれた場合に、自分を止めないために使う
invoked_from=$(pwd -P)
cd "$main"
if ! command -v lsof >/dev/null; then
	echo "STOP: lsof が無い。worktree の中で動いているプロセスを確かめられないので、何もしない"
	exit 1
fi
git fetch --prune --quiet origin

# cwd が dir の中にあるプロセスの PID (dir 自身を含む)
pids_in() {
	# lsof はシンボリックリンクを解決したパスを返すので、比べる側も解決しておく
	local dir
	dir=$(cd "$1" 2>/dev/null && pwd -P) || dir=$1
	# lsof は一部のプロセスを読めないだけで 0 以外を返すことがあるので、終了コードでは止めない
	{ lsof -a -d cwd -F pn 2>/dev/null || true; } | awk -v dir="$dir" '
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
	# status が失敗した (index が壊れているなど) ときに、空の出力を「変更なし」と読まない
	if ! st=$(git -C "$path" status --porcelain 2>/dev/null); then
		echo "keep: $label — git status に失敗した"
		continue
	fi
	if [ -n "$st" ]; then
		echo "keep: $label — 未コミットの変更がある"
		continue
	fi
	if [ -z "$branch" ]; then
		echo "keep: $label — detached HEAD"
		continue
	fi
	# git worktree remove は中に置いた別の worktree (.claude/worktrees/<名前> など) ごと消すので、それがあれば残す
	if awk -v p="$path/" 'index($0, p) == 1 { found = 1 } END { exit !found }' <<<"$registered"; then
		echo "keep: $label — 中に別の worktree がある"
		continue
	fi
	# 計画のファイル (.claude/plans。ignore している) も git worktree remove が黙って消すので、あれば残す
	if [ -n "$(find "$path/.claude/plans" -type f -print -quit 2>/dev/null || true)" ]; then
		echo "keep: $label — .claude/plans に計画のファイルがある"
		continue
	fi
	# git worktree remove は ignore されたファイルを黙って消す。.env など手で置いたものが (サブフォルダも含めて) あれば残す
	envs=$(find "$path" \( -name node_modules -o -name .git \) -prune -o \( -name .env -o -name '.env.*' \) ! -name .env.example -print 2>/dev/null || true) # 読めないフォルダがあっても set -e で止めない
	if [ -n "$envs" ]; then
		echo "keep: $label — ignore された .env がある: $(echo $envs | tr '\n' ' ')"
		continue
	fi
	ref="refs/heads/$branch" # ブランチ名がフォルダやタグと同じでも曖昧にならないように

	reason=""
	tip=$(git rev-parse "$ref")
	# 同じ名前のブランチを切り直したときに昔のマージ済みの PR を拾わないよう、PR の head がこのブランチの先頭と同じものだけを見る。
	# squash でマージするとリモートのブランチは消え main に同じコミットも無いので、push 済みかではなくこれで判断する
	merged_pr=$(gh pr list --head "$branch" --state merged --json number,headRefOid --jq ".[] | select(.headRefOid == \"$tip\") | .number" 2>/dev/null || true)
	if [ -n "$merged_pr" ]; then
		reason="PR がマージ済み (#$merged_pr)"
	elif git merge-base --is-ancestor "$ref" origin/main; then
		# main に含まれているが、マージ済みの PR は無い (main から進んでいない、または直接 main に入った)。
		# 別のセッションが作った直後の worktree (cwd が外にあるとプロセスの確認で守れない) を消さないよう、
		# ブランチの最後の更新 (reflog) と worktree の作成 (.git ファイル) のどちらかが 24 時間以内なら残す
		# %ct はコミットの日時で、古いコミットから切ったばかりのブランチを古いと見てしまう。reflog の記録の日時 (@{<unix 時刻>}) を取る
		last=$(git log -g -1 --format=%gd --date=unix "$ref" 2>/dev/null | sed -n 's/.*@{\([0-9]*\)}$/\1/p' || true)
		if [ $(($(date +%s) - ${last:-0})) -lt 86400 ] || [ -n "$(find "$path/.git" -maxdepth 0 -mmin -1440 2>/dev/null || true)" ]; then
			echo "keep: $label — main から進んでいないが、作ってから (最後の更新から) 24 時間たっていない"
			continue
		fi
		reason="main から進んでいない (24 時間以上使っていない)"
	fi
	if [ -z "$reason" ]; then
		unpushed=$(git rev-list --count "$ref" --not --remotes)
		if [ "$unpushed" != "0" ]; then
			echo "keep: $label — マージされていない (push していないコミットが $unpushed 件ある)"
		else
			echo "keep: $label — マージされていない"
		fi
		continue
	fi

	# lock されている、後から ignore されていないファイルが増えたなどで消せないときは、残して次へ進む
	if ! run git worktree remove "$path"; then
		echo "keep: $label — git worktree remove に失敗した"
		continue
	fi
	echo "remove: $label — $reason"
	# ほかで checkout されている、ref が lock されているなどで消せなくても、残りの処理は続ける
	run git branch -D "$branch" || echo "keep: ブランチ $branch — git branch -D に失敗した"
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
	# 登録済みの worktree の中のフォルダ (.worktrees/<名前> に直接置いた worktree の src など) は残骸ではない
	# (メインの checkout はすべてのフォルダを含むので除く)
	if awk -v d="$dir" -v m="$main" '$0 != m && index(d, $0 "/") == 1 { found = 1 } END { exit !found }' <<<"$registered"; then
		continue
	fi
	# 登録済みの worktree を中に含むフォルダ (.claude/worktrees/docs/design-system の docs など) は残骸ではない。
	# その中にある別の残骸は見ない (入れ子の置き方は想定していない。壊さないことだけ守る)
	if awk -v d="$dir/" 'index($0, d) == 1 { found = 1 } END { exit !found }' <<<"$registered"; then
		continue
	fi
	found=true
	# このスクリプトを呼んだセッション自身がこのフォルダの中にいるなら、止めない・消さない
	real_dir=$(cd "$dir" && pwd -P)
	if [ "$invoked_from" = "$real_dir" ] || [ "${invoked_from#"$real_dir"/}" != "$invoked_from" ]; then
		echo "keep: $dir — 未登録だが、このスクリプトを呼んだセッションがこの中にいる"
		continue
	fi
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
