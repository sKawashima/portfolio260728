---
name: review-pr
description: PR を出した後、/code-review (high) で PR をレビューして指摘に対応する (直して push)。指摘が残らなくなり CI が通ったらマージし、sync-main と cleanup-worktrees を流す。PR を作成した直後に使う。引数は PR 番号
---

# review-pr

PR のレビューは `/code-review` で行う。

マージの条件はこのスキルが正。CLAUDE.md はここを参照する。

## CodeRabbit と CI の Claude Code Review は無視する

このリポジトリには CodeRabbit(`coderabbitai`)が入ったままだが、レビューには使わない。GitHub Actions の Claude Code Review(チェック名 `claude-review`)はワークフロー(`.github/workflows/claude-code-review.yml`)を消したが、消す前に切ったブランチの PR ではまだ走るので、同じく使わない。

- これらのコメント・レビュー・スレッドは読まない。返信も resolve もしない
- これらのチェック(名前が `CodeRabbit` と `claude-review`。以下「無視するチェック」)は待たず、結果も見ない
- マージの条件にこれらの状態(未解決のスレッド、Changes requested)を数えない

以下で「人のレビュー」と書くのは、bot(GitHub 上の種類が `Bot`。CodeRabbit・Claude・github-actions など)以外が付けたもの。bot のコメントは指摘として扱わない。

このスキルが自分で投稿するコメントは、先頭の行を決まった形にして、人のコメントと区別する(このスキルは `gh` のユーザー、ふつうはリポジトリの持ち主としてコメントするので、作者の名前では区別できない):

- レビューの記録: `## /code-review (high) <SHA>`(3)。レビュー 1 回につき 1 件だけ投稿する(0 の回数の数え方がこれに依存する)
- 衝突の解消のあとのレビューの記録: `## /code-review (high, 衝突の解消後) <SHA>`(3)。レビューの回数には数えない
- 衝突の解消の記録: `## review-pr: 衝突の解消 <SHA>`(5)。レビューの回数には数えない
- 人の指摘(スレッドではないもの)への返答: `## review-pr: 返答`。いつ投稿してもよく、レビューの回数には数えない
- スクリーンショット: `## Screenshot`

## 0. 始める前に確かめる

1 を始めるたびに、毎回確かめる。

```bash
gh pr view <PR 番号> --json state,headRefName,headRefOid,comments --jq '.state, .headRefName, .headRefOid, ([.comments[] | select(.body | startswith("## /code-review (high)"))] | length), (.comments[] | .body | split("\n")[0] | select(startswith("## /code-review")))'
git branch --show-current
git status --porcelain
git rev-parse HEAD
```

- PR が `CLOSED` なら、何もせずに報告して終わる。`MERGED` なら、前の実行がマージのあとで止まったのかもしれないので、7(マージの後)を流してから報告して終わる(7 はどの手順も、済んでいれば何もしない)
- 今いるブランチが PR の `headRefName` でなければ止まる。PR のブランチの checkout(worktree)で実行し直す。main やほかのブランチに修正をコミットしない
- 未コミットの変更があれば止まって報告する
- ローカルの `HEAD` と PR の `headRefOid` が違うときは、まず `git fetch origin <headRefName>` して、`git rev-list --count origin/<headRefName>..HEAD`(ローカルにだけあるコミット)と `git rev-list --count HEAD..origin/<headRefName>`(リモートにだけあるコミット)を数え、どれに当たるかを決める
  - **ローカルにだけある**(前者が 0 でなく、後者が 0。コミットしてから push する前にセッションが切れたなど) → `git push origin HEAD:<headRefName>` してから 0 をやり直す
  - **リモートにだけある**(前者が 0 で、後者が 0 でない。ほかから push された) → `git pull --ff-only origin <headRefName>` で取り込んでから 0 をやり直す(`--no-track` で切ったブランチには upstream が無いので、リモートとブランチを明示する)。取り込めなければ止まって報告する
  - **どちらも 0**(手元とリモートのブランチは同じなのに、PR の head だけが違う。push した直後で GitHub 側の更新が遅れている) → 下のスクリプトを **Bash の `run_in_background: true`** で起動して待つ(前面の `sleep` は使えない)。`MISMATCH` で終わったら止まって報告する

    ```bash
    PR=<PR 番号> SHA=$(git rev-parse HEAD); deadline=$((SECONDS + 60))
    until [ "$(gh pr view "$PR" --json headRefOid --jq .headRefOid)" = "$SHA" ]; do
    	[ $SECONDS -ge $deadline ] && { echo "MISMATCH"; exit 1; }
    	sleep 5
    done
    echo "MATCH"
    ```

  - **どちらも 0 でない**(分岐している) → 止まって報告する

一致したコミットの SHA(`git rev-parse HEAD` の 40 文字そのまま)を「レビューするコミット」として控える。

- 記録のコメント(`## /code-review (high)` と `## /code-review (high, 衝突の解消後)` の両方)のうち、このコミットの SHA(先頭 7 文字でよい)が見出しに入っているものがすでにあれば、このコミットはレビュー済み。1〜3 を飛ばして 5 に進む(CI の待ちの途中で止まった、セッションが切れたなどで、同じコミットを 2 回レビューしない)
- **レビューは 1 つの PR で合計 5 回まで。**回数は、PR に付いている `## /code-review (high)` で始まるコメントの数で数える(セッションをまたいでも同じ数になる。`## /code-review (high, 衝突の解消後)` は `(high)` で始まらないので数に入らない)。やり直しの理由は問わない。すでに 5 件あるなら、下の「例外」に当たる場合を除いて、レビューはせずに 5 へ進む(「4. 繰り返す」の「5 回目のレビューのあと」のとおり)
- **例外: 衝突の解消のあとのレビュー。**「レビューするコミット」が、5 の「base との衝突」で衝突を解消したマージコミット(コミットメッセージに `Review-PR: conflict-resolution` の trailer がある。`git log -1 --format='%(trailers:key=Review-PR,valueonly)' <SHA>` が `conflict-resolution` を返す)なら、そのレビューは回数に数えない。5 件あってもレビューし、3 の記録は `## /code-review (high, 衝突の解消後) <SHA>` の形で投稿する
  - 数えないのはそのコミットの 1 回だけ。その指摘を直して push したあとは、ふつうどおり 0 からやり直す(次のレビューは回数に数え、5 件あればレビューせずに 5 へ進む)
  - **5 回目のあとに数えないレビューをするのは 1 回まで。**上のコマンドが出す見出しは投稿の順に並ぶ。5 件目の `## /code-review (high)` より後ろに `## /code-review (high, 衝突の解消後)` がすでにあれば、この例外は使わず、レビューせずに 5 へ進む(CI の失敗を直す push と同じ扱い)

## 1. レビューする

Skill ツールで `code-review` を `high <PR 番号>` で起動する(レベルは high。`--fix` / `--comment` は付けない)。

## 2. 指摘に対応する

レビューの指摘に加えて、**この時点でわかっている CI の失敗と人のレビューコメント(5 の方法で見る)も一緒に拾う。**直すものは 1 回の push にまとめる(あとから 1 つずつ見つけてレビューをやり直さない。base との衝突の解消だけは 5 のとおり別に push する)。

指摘ごとに判断する:

- **正しい指摘** → 直す。`pnpm biome check --no-errors-on-unmatched --files-ignore-unknown=true src/` と `pnpm build` を通してからコミット(emoji + 英語)する
- **正しくないと判断した指摘** → 直さない。理由を根拠(コード・仕様・docs)つきで残す
- **仕様の判断が要る指摘**(CLAUDE.md の「仕様を独断で決めない」に当たるもの。拒否するか・初期値・表示の範囲・既存データの扱いなど) → 直さず、AskUserQuestion でユーザーに聞く。答えが出たら対応して続ける
- UI に変化が出る修正は、CLAUDE.md どおり描画を確認してスクリーンショットを PR に添付する

直した指摘や直さないと決めた指摘で、作業ログ(`docs/works/`)の「何をしたか」「判断」が変わるなら、同じ push で作業ログも直す(CLAUDE.md の「Work Logging Rule」)。

**対応のたびに、コミットして push するところまで行う。**直したものをローカルに溜めたまま次のレビューや確認に進まない。1 回の対応で直したものは、まとめて 1 回 push する。

## 3. 結果を PR に残す

レビュー 1 回ごとに、結果を PR コメント 1 件にまとめる(`gh pr comment`)。

- 1 行目は `## /code-review (high) <レビューしたコミットの SHA>`(0 の回数の数え方がこの形に依存する。変えない)。衝突の解消のあとのレビュー(0 の「例外」)だけは `## /code-review (high, 衝突の解消後) <レビューしたコミットの SHA>` にする
- 指摘ごとに、対応(直したコミットの SHA、または直さない理由)を書く
- 指摘が 0 件ならそう書く

## 4. 繰り返す

1〜4 回目のレビューと、回数に数えないレビュー(0 の「例外」)のあと:

- **push した** → 0 からやり直す(直した内容も見る)
- **push していない**(指摘が 0 件、または全部直さないと判断した) → 5 に進む

**5 回目のレビューのあと: 指摘に対応して push したら、もうレビューしない。**レビューは細かい指摘がいくらでも出続けることがあるので、5 回で打ち切る。

- 5 回目の指摘にも、1〜4 回目と同じように対応する(2 と 3 のとおり。直してコミット・push し、結果を PR コメントに残す)
- 6 回目のレビューはしない。5 回目の対応を push したら、そのまま 5 に進み、条件がそろえばマージする(「今の head を見て指摘が残っていない」の条件は、5 回目の対応を終えた時点で満たしたものとして扱う)
- そのあとに push するのは、CI の失敗を直すときと、人の指摘に対応するときと、base との衝突を解消するときだけ。CI の失敗と人の指摘の push のあとはレビューをやり直さない。衝突の解消の push のあとだけは、0 の「例外」のとおり回数に数えないレビューをする。ただし 5 回目のあとにこれをするのは 1 回まで(2 度目の衝突の解消は、CI の失敗を直す push と同じでレビューしない)
- 回数に数えないレビューの指摘を直して push したら、ほかの push と同じく 0 からやり直す(5 件に達しているので、0 がレビューせずに 5 へ回す)。push しなかった(指摘が 0 件、または全部直さない)ときは 5 に進む

## 5. CI と人のレビューを確かめる

### base との衝突

下の「CI」の、CI を待つスクリプトを起動する前に、毎回 base との衝突を確かめる。衝突していると `pull_request` のワークフローが起動せず、`lint` と `build` が出ないまま 5 分待つことになるため。

下のスクリプトを **Bash の `run_in_background: true`** で起動する。`gh pr view --json mergeable` は GraphQL の `MergeableState`(`MERGEABLE` / `CONFLICTING` / `UNKNOWN`)を返し、GitHub の GraphQL のリファレンスでは `UNKNOWN` は「まだ計算している」の意味なので、5 秒ごとに取り直して最大 60 秒待つ。`DELAY` は、最初に取る前に待つ秒数(ふだんは `0`。下の「GitHub の値が古い」ときに `30`。前面の `sleep` は使えないので、スクリプトの中で待つ)。

```bash
PR=<PR 番号> DELAY=<0 か 30>
sleep "$DELAY"; deadline=$((SECONDS + 60))
while :; do
	m=$(gh pr view "$PR" --json mergeable --jq .mergeable) || { echo "ERROR"; exit 2; }
	case "$m" in
		MERGEABLE | CONFLICTING) echo "$m"; exit 0 ;;
		UNKNOWN) ;;
		*) echo "ERROR: mergeable が想定外の値: '$m'"; exit 2 ;;
	esac
	[ $SECONDS -ge $deadline ] && { echo "UNKNOWN: 60 秒たっても決まらない"; exit 3; }
	sleep 5
done
```

- `MERGEABLE` → 衝突は無い。CI に進む
- `CONFLICTING` → 衝突を解消する(下)
- `UNKNOWN` → 止めて報告する
- `ERROR` → `gh` が失敗したか、想定外の値が返った。原因を見て、直せなければ止めて報告する

衝突の解消は、base をマージコミットで取り込んで行う(rebase や force push はしない)。**取り込むのは、未 push のコミットが無いとき(`git rev-parse HEAD` が PR の `headRefOid` と同じとき)だけ。**違えば先に push して 0 からやり直す。衝突の解消のマージコミットは、ほかの修正と同じ push にまとめず、それだけを push する(0 の「例外」は head のコミットだけを見るため。2 の「1 回の push にまとめる」の例外)。

1. `gh pr view <PR 番号> --json baseRefName --jq .baseRefName` で base を確かめ、`git fetch origin <base>` → `git merge --no-ff --no-commit origin/<base>` で取り込む(`--no-commit` を付けないと、手元で衝突しなかったとき git の既定のメッセージでコミットされてしまう)
   - **衝突が無かった**(`Already up to date.`、または `Automatic merge went well`) → GitHub の `mergeable` が古い値のままのことが多い。何もコミットしない(`Automatic merge went well` なら `git merge --abort` で戻す)。`DELAY=30` で上のスクリプトを起動して確かめ直す。それでも `CONFLICTING` なら、`Already up to date.` だったときは止めて報告する。`Automatic merge went well` だったときは(GitHub と手元で衝突の判定が違うことがある)、もう一度 `git fetch` と `git merge --no-ff --no-commit` で取り込み(ここでは確かめ直しに戻らない)、衝突が無ければそのまま 3〜6 のとおり進める(衝突したら 2 から)。ただし 4 の trailer は付けない(このマージのレビューはふつうに数える)
   - 衝突以外の理由で `git merge` が失敗した(未追跡のファイルが上書きされるなど) → `git merge --abort` で戻して(マージが始まっていれば)、止めて報告する
2. 衝突を解消し、解消したファイルを `git add` する。ただし次のファイルは手で混ぜない:
   - `package.json` か `pnpm-lock.yaml` が衝突した → `package.json` の衝突を先に解消し、`git checkout --theirs pnpm-lock.yaml` で base の側を取ってから `pnpm install` で作り直し、`git add package.json pnpm-lock.yaml` する

   どちらの変更を残すかに仕様の判断が要るとき(CLAUDE.md の「仕様を独断で決めない」に当たるもの)は、AskUserQuestion でユーザーに聞く。解消をやめて止まるときは、`git merge --abort` で戻してから止まる(マージの途中のまま残すと、次の 0 で未コミットの変更として止まる)
3. 取り込んだ変更に `pnpm-lock.yaml` が入っていて(`git diff --cached --name-only HEAD | grep -qx pnpm-lock.yaml`)、2 で作り直していなければ、`pnpm install --frozen-lockfile` で依存を合わせる
4. `pnpm biome check --no-errors-on-unmatched --files-ignore-unknown=true src/` と `pnpm build` を通す。通らなければ(base で名前が変わった関数を PR が呼んでいるなど)、直してそれも `git add` し、このマージコミットに含める(別のコミットにしない。0 の「例外」が head の 1 コミットしか見ないため)。通ったら `git commit -m '🔀 Merge <base> into <PR の headRefName>' --trailer 'Review-PR: conflict-resolution'` でコミットして push する(0 の「例外」はこの trailer で衝突の解消を見分ける。衝突が無かったマージや、手で base を取り込んだマージには付けない)
5. push したらすぐ、`## review-pr: 衝突の解消 <push したコミットの SHA>` のコメントに、衝突したファイル・どう解消したか・4 で直したものを書く(5 回目のあとで、このマージがレビューされない場合にも記録を残すため)
6. 0 からやり直す。trailer を付けたなら、0 の「例外」のとおり、このコミットのレビューは回数に数えない

### CI

PR に付いたチェックのうち、無視するチェック(`CodeRabbit` と `claude-review`)以外のすべてを CI として扱う(GitHub Actions の `CI` ワークフローの `lint` と `build` など)。

```bash
gh pr checks <PR 番号> --json name,bucket,workflow,link
```

`no checks reported` のエラーで終わるのは、チェックが 1 つも無いとき。チェックが無いものとして下の判定に進む。

必ず出るはずのチェックは、名前で決める:

- PR のブランチに `.github/workflows/ci.yml` がある → `lint` と `build` という名前のチェックが必ず出る。push の直後はまだ出ないことがあるので、両方出るまで待つ。**5 分待っても出なければ**止まり、原因を調べて報告する。待っているあいだに base が進んで衝突したなら、上の「base との衝突」のとおり解消する
- `ci.yml` が無い → 必ず出るチェックは無い。ただし外部のサービスのチェックは push から少し遅れて出ることがあるので、push から 1 分待っても無視するチェック以外が 1 つも出なければ、CI がまだ無いものとして CI の条件を飛ばす(下のスクリプトが待つ)

`bucket` の読み方(無視するチェックは除く):

- `pending` がある、または必ず出るはずの `lint` / `build` がまだ出ていない → 待つ(下のコマンド)
- `fail` または `cancel` がある → 失敗
- すべて `pass` か `skipping` で、必ず出るはずの `lint` / `build` も出ている → CI は通っている

待つときは、下のスクリプトを **Bash の `run_in_background: true`** で起動する。締め切りはスクリプトが自分で持つ(Bash ツールの `timeout` には頼らない)。終わると通知が来るので、それまで待つ。`gh pr checks --watch` は無視するチェックまで待ってしまうので使わない。`NEED_CHECK` は、`ci.yml` があれば `1`、無ければ `0`。

```bash
PR=<PR 番号> NEED_CHECK=<0 か 1>
deadline=$((SECONDS + 1800)); appear_deadline=$((SECONDS + 300)); settle=$((SECONDS + 60))
err=$(mktemp)
while :; do
	if ! out=$(gh pr checks "$PR" --json name,bucket 2>"$err"); then
		if grep -q "no checks reported" "$err"; then out='[]'; else echo "ERROR: $(cat "$err")"; exit 2; fi
	fi
	if ! counts=$(jq -r '["CodeRabbit", "claude-review"] as $ignore | [([.[] | select(.name == "lint" or .name == "build") | .name] | unique | length), ([.[] | select(.name as $n | $ignore | index($n) | not)] | length), ([.[] | select((.name as $n | $ignore | index($n) | not) and .bucket == "pending")] | length)] | @tsv' <<<"$out"); then
		echo "ERROR: gh pr checks の出力を読めない: $out"; exit 2
	fi
	read -r required others pending <<<"$counts"
	if [ "$NEED_CHECK" = 1 ] && [ "$required" -lt 2 ]; then
		[ "$(gh pr view "$PR" --json mergeable --jq .mergeable)" = CONFLICTING ] && { echo "CONFLICTING"; exit 5; }
		[ $SECONDS -ge $appear_deadline ] && { echo "NO_CHECK: 5 分待っても lint / build が出ない"; exit 3; }
	elif [ "$others" = 0 ] && [ $SECONDS -lt $settle ]; then
		: # 遅れて出るチェック (外部のサービスなど) を 1 分は待つ
	elif [ "$pending" = 0 ]; then
		echo "DONE"; exit 0
	fi
	[ $SECONDS -ge $deadline ] && { echo "TIMEOUT: 30 分たっても終わらない"; exit 4; }
	sleep 15
done
```

- `DONE` → `gh pr checks` を取り直して `bucket` を読む
- `ERROR` → `gh` が失敗した(認証・ネットワークなど)。原因を見て、直せなければ止めて報告する
- `NO_CHECK` → 上の「5 分待っても出なければ」のとおり
- `CONFLICTING` → `lint` / `build` を待つあいだに base が進んで衝突した。上の「base との衝突」のとおり解消する
- `TIMEOUT` → 失敗とは見なさず、止めて状況をユーザーに報告する

失敗したら原因を見て直し、push して 0 からやり直す。**同じ原因で 2 回続けて失敗したら**(直せない失敗、不安定なジョブなど)、止めてユーザーに報告する。

### 人のレビュー

人が付けたコメント・レビュー・未解決のスレッドを見る。コメントとレビューは時刻の順に並べ、このスキルの記録との前後がわかるようにする:

```bash
gh api graphql -f query='query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){pullRequest(number:$n){comments(last:100){nodes{author{__typename login} createdAt body}} reviews(last:100){nodes{author{__typename login} submittedAt state body}}}}}' -f o=<owner> -f r=<repo> -F n=<PR 番号> --jq '.data.repository.pullRequest | {comments_total: (.comments.nodes | length), reviews_total: (.reviews.nodes | length), items: ([(.comments.nodes[] | {at: .createdAt, kind: "comment", type: .author.__typename, author: .author.login, state: null, body}), (.reviews.nodes[] | {at: .submittedAt, kind: "review", type: .author.__typename, author: .author.login, state, body})] | map(select(.type != "Bot")) | sort_by(.at))}'
gh api graphql -f query='query($o:String!,$r:String!,$n:Int!,$after:String){repository(owner:$o,name:$r){pullRequest(number:$n){reviewThreads(first:100,after:$after){pageInfo{hasNextPage endCursor} nodes{id isResolved comments(first:100){pageInfo{hasNextPage} nodes{databaseId author{__typename login} path line body}}}}}}}' -f o=<owner> -f r=<repo> -F n=<PR 番号>
```

- コメント・レビューのうち、先頭が `## /code-review (high`・`## review-pr: 返答`・`## review-pr: 衝突の解消`・`## Screenshot` のものは、このスキルが投稿したものなので飛ばす。本文が空で `state` が `COMMENTED` のレビュー(スレッドへの返信で作られる)も飛ばす。本文が空でも `CHANGES_REQUESTED` / `APPROVED` のレビューは飛ばさない(下の Changes requested の判定に使う。インラインのコメントだけを付けた Changes requested は本文が空になる)
- 残ったものが人の指摘。それより後の時刻の `## review-pr: 返答` で、その指摘への対応を書いていれば対応済み。ただし、その指摘への最新の返答が `未決` なら未対応のまま(ユーザーの判断待ち)
- スレッドは、bot 以外(`author.__typename` が `Bot` でない)のコメントが 1 つでも入っていれば人のスレッドとして読む(CodeRabbit が開いたスレッドに人が返信している場合も含む)。bot のコメントしか無いスレッドだけを飛ばす。対応済みかは resolve 済みかどうかで判断する
- コメント・レビューが 100 件を超える PR では古いものが取れない。超えていたら(bot を除く前の件数 `comments_total` か `reviews_total` が 100 なら)止めてユーザーに報告する
- `reviewThreads` の `hasNextPage` が true なら、`-f after=<endCursor>` を付けて続きを取る。全部見るまで「未解決のスレッドは無い」と判断しない
- 1 つのスレッドのコメントが 100 件を超える(`comments.pageInfo.hasNextPage` が true)ときは、取りこぼしがあるので止めてユーザーに報告する

人の指摘があれば「2. 指摘に対応する」と同じ基準で対応する。

- **直した** → スレッドに「どう直したか(コミットの SHA)」を返信して resolve する。push したら 0 からやり直す
- **直さないと判断した** → 理由を返信する。**resolve はしない。**スレッドが未解決のまま残るのでマージの条件を満たさない。マージせずにユーザーに報告し、判断を待つ(人の指摘を、こちらの判断だけで退けてマージしない)

スレッドではない指摘(PR コメント、レビューの本文)も同じ:

- **直した** → `## review-pr: 返答` のコメントに、どの指摘をどう直したか(コミットの SHA)を書く
- **直さないと判断した** → `## review-pr: 返答` のコメントに理由と `未決: ユーザーの判断待ち` を書き、**マージせずにユーザーに報告し、判断を待つ。**スレッドと違って未解決の印が残らないので、この `未決` が印になる。ユーザーが判断したら、その結果(`解決: <ユーザーの判断>`)を新しい `## review-pr: 返答` に書く

```bash
# スレッドへの返信 (comment_id はスレッドの先頭コメントの databaseId)
gh api repos/<owner>/<repo>/pulls/<PR 番号>/comments/<comment_id>/replies -f body='...'
# スレッドの resolve (thread_id は reviewThreads の id)
gh api graphql -f query='mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}' -f id=<thread_id>
```

人(bot 以外)のレビューが Changes requested のまま残っているときは、指摘に対応して返信したうえで、マージせずにユーザーに報告する。取り下げるか承認するかは、レビューした人が決める。

残っているかどうかは、その人のレビューのうち `state` が `APPROVED` / `CHANGES_REQUESTED` / `DISMISSED` のものだけを見て、最新が `CHANGES_REQUESTED` かで決める。`COMMENTED` は数えない(スレッドに返信するだけで `COMMENTED` のレビューが増え、Changes requested が隠れるため)。

## 6. マージする

次の条件がすべてそろったらマージする。そろうまではマージしない。

- 今の head のコミットを `/code-review` で見て、対応の要る指摘が残っていない。または、5 回目のレビュー(と、そのあとの回数に数えないレビュー)の指摘への対応を終えている(4 の「5 回目のレビューのあと」)
- CI が通っている(CI がまだ無い間は除く。5 の判定による)
- 人が付けた未解決のレビュースレッドが無い
- 人の Changes requested が残っていない
- 人の指摘(スレッドではないもの)で、未対応のもの(最新の返答が `未決` のものを含む)が無い

```bash
gh pr merge <PR 番号> --merge --match-head-commit <マージするコミットの SHA (40 文字)>
```

`--match-head-commit` で、指定したコミットが head のときだけマージされる。指定するのは、レビューしたコミット(5 回目のあとに push した場合は、その push したコミット)の `git rev-parse HEAD` の 40 文字そのまま。記録のコメントに書いた短い SHA では GitHub に拒否される。ほかから push されていて失敗したら 0 からやり直す。

マージコミットで入れる。衝突でマージできないとき(CI を待つあいだに base が進んだなど。`--match-head-commit` を付けても、衝突していれば `gh pr merge` は失敗する)は、5 の「base との衝突」のとおり解消して 0 からやり直す。

## 7. マージの後

1. リモートのブランチを消す(リポジトリの設定でマージ時に自動で消えるので、ふつうはもう無い。すでに無ければ飛ばす)

   ```bash
   git push origin --delete <PR の headRefName>
   ```

2. メインの checkout(`git worktree list` の 1 行目)が PR のブランチにいるなら、main に切り替える(`sync-main` は main にいないと止まる)

   ```bash
   git -C <メインの checkout> switch main
   ```

3. CLAUDE.md どおり `sync-main` → `cleanup-worktrees` を続けて流す
4. 2 で切り替えた場合は、マージ済みのローカルのブランチを消す(`sync-main` で main にマージコミットが入ったあとなので `-d` で消せる。消せなければ残して報告する)。worktree で作業していた場合、`cleanup-worktrees` はこのセッション自身の worktree を消さない。その worktree とブランチは残り、あとで別のセッションが `cleanup-worktrees` を流したときに消える。残ったことを報告に書く

   ```bash
   git -C <メインの checkout> branch -d <PR の headRefName>
   ```

5. 本番のデプロイが通ったかを確かめる(どの PR でも。main への push で GitHub Actions の `Build & Deploy`(`.github/workflows/deploy.yml`。ビルドして FTP で上げる)が走る)。マージコミット(`gh pr view <PR 番号> --json mergeCommit --jq .mergeCommit.oid`)で走ったワークフローの結果を、下のスクリプトを **Bash の `run_in_background: true`** で起動して待ち、**終わりの通知が来るまで 6 の報告をしない。**`success` 以外で終わったら、報告に書いてユーザーに伝える(本番は前のデプロイのまま残っている)

   ```bash
   SHA=<マージコミットの SHA>; deadline=$((SECONDS + 1200))
   while :; do
   	st=$(gh run list --workflow deploy.yml --commit "$SHA" --json status,conclusion --jq '.[0] | if . == null then "none" elif .status == "completed" then .conclusion else .status end') || { echo "ERROR"; exit 2; }
   	case "$st" in none | queued | in_progress | waiting | pending | requested) ;; *) echo "$st"; exit 0 ;; esac
   	[ $SECONDS -ge $deadline ] && { echo "TIMEOUT: $st"; exit 3; }
   	sleep 15
   done
   ```

6. レビューの回数・直した指摘・直さなかった指摘を報告する
