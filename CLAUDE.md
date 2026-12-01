## Task Manegement Rule

一つの作業につき複数のPRに分けるべきと判断したタスクは別の担当者が見ても必要十分な情報をIssueにまとめて作成する。
必要であればサブタスクやリレーションを行いIssue同士の関係性を可視化する。

## Work Logging Rule

**作業が完了したら必ず `docs/works/` に作業ログを残すこと。**

- ファイル名: `{workid}_{作業名}.md`
- workid: 対応するIssue番号を3桁ゼロ埋めで使う (例: Issue #1 → `001`、Issue #61 → `061`)。Issueなし作業は、その作業の PR 番号を使う(PR を出す前に作るので、`gh api repos/{owner}/{repo}/issues -X GET -f state=all -f per_page=1 --jq '.[0].number'` で最新の Issue / PR 番号を見て、その次の番号にする。既存ファイルや Issue の番号と被らないようにするため)
- 作業名: スネークケースで簡潔に (例: `spike_lcu_connection`)
- 内容: 何をしたか・判断・課題（任意）・次のステップ（任意）

例: `docs/works/061_windows_support.md`

コードフェンスには言語タグを付けること。例: `ts`, `json`, `text` など。

## General Rule

**コマンドは必ず1つずつ実行する。** `&&` で連結したり並列実行しないこと。
ただし、スキル(`.claude/skills/`)に書かれた待ち合わせなどのスクリプトは、書かれたとおり 1 つのスクリプトとして実行してよい。

## 進め方

- タスク管理は GitHub Issues(`gh issue list`)。Issueに着手する際は `gh issue edit <番号> --add-assignee @me` で自身にアサインしてから進める
- 着手時に今いるブランチを確かめる
  - ベースブランチ(main)以外なら、渡された worktree・ブランチでそのまま進め、新たに worktree やブランチを作らない
  - ただし、そのブランチの PR がマージ済みか、ブランチが別の Issue・PR のものか、detached HEAD なら、`git fetch` してから、同じ worktree の中で `origin/main` から新しいブランチを切る(`git switch --no-track -c <名前> origin/main`)。元のブランチの PR がマージ済みなら `git branch -d` で消す(消せなければ残して報告する)
  - detached HEAD でも、`/code-review` の fork などで PR のブランチから外れただけなら、新しいブランチは切らずにそのブランチに戻す。HEAD にどのブランチにも無いコミットがあれば、切り替える前に止めて報告する
  - main にいるときだけ worktree を切ってから進める(置き場所は `.worktrees/<種類>/<名前>`。例: `.worktrees/task/foo`)
  - どの場合も、node_modules が無いか、`pnpm-lock.yaml` が `origin/main` と違えば `pnpm install --frozen-lockfile` する
- PR がマージされたら `sync-main` スキルでメインの checkout(main)を最新にし、`cleanup-worktrees` スキルで、マージ済み・使っていない worktree と消えた worktree の残骸を片付ける。別セッションが使っている worktree や未 push のコミットがあるものは残す
- **憶測で回答しない。**
- **仕様を独断で決めない。実装前に確認する。** Issue・docs に書かれていない挙動(表示するか、初期値、表示の範囲、既存データの扱い、上限値など)が実装に要るとわかったら、その時点で実装を止め、決めごとを「何を・選択肢・推奨と理由」の形で列挙してユーザーに確認する。「推奨案で進めます」と書いて先に実装するのも独断に含む。確認が取れたものだけ実装する
- 確認は本文に箇条書きで並べず、AskUserQuestion ツールの質問形式で投げる。推奨案は先頭の選択肢に「(推奨)」を付け、理由は選択肢の説明に書く
- **外部 API・ライブラリの性質は公式仕様で確かめてから提案する。** 仕様に無いことは「仕様に無い」と書く
- UI に変化がある変更は build + preview で実際に描画を確認し、該当部分のスクリーンショットを PR にコメントで添付する(`gh` CLI は画像添付不可。ブラウザで PR のコメント欄にアップロードする)。コメントの 1 行目は `## Screenshot` にする(`review-pr` が人の指摘と見分けるため)。この投稿は毎回の確認なしで行ってよい
- CLAUDE.md・README・`docs/` の記述が変更で古くなるなら、同じ PR で直す。作業中に実態とずれた記述を見つけたときも直す
- 検証コマンド: `pnpm biome check --no-errors-on-unmatched --files-ignore-unknown=true src/`(lint)、`pnpm build`(CI の `lint` / `build` と同じ)

## Commit & PR Rule

適切なグループごとに commit する。
commit message は冒頭にその変更に合うemojiを入れて英語で作る。

実装が終わり、検証コマンド(`pnpm biome check --no-errors-on-unmatched --files-ignore-unknown=true src/` と `pnpm build`)が通ったら、確認なしで `create-pr` スキルでコミットして PR を出す。ブランチは「進め方」に従って切る。
main への直コミット禁止。

`.claude/settings.local.json` も commit 対象に含める（権限設定をチームで共有するため）。

PRは `create-pr` スキルを参照する。

PR を出したら `review-pr` スキルでレビューする。`/code-review`(high)で PR を見て、指摘には直して push まで自動で対応し、結果を PR コメントにまとめる。仕様の判断が要る指摘だけはユーザーに聞く。対応のたびにコミットして push し、新しい head でまた見る。レビューは 5 回までで、5 回目の指摘に対応したら、もうレビューせずにマージへ進む。CI を待つ前に base との衝突を確かめ、衝突していれば base を取り込んで解消する(解消のあとのレビューは 5 回に数えない。5 回目のあとにするのは 1 回まで)。CodeRabbit と、古いブランチで走る CI の Claude Code Review(`claude-review`)のコメントとチェックは無視する。**マージの条件(`review-pr` スキルの「6. マージする」が正)がそろうまではマージしない。**条件がそろったら、マージコミットでマージして `sync-main` → `cleanup-worktrees` を流す(review-pr の中のコミット・push・マージは毎回の確認なしで行ってよい)
