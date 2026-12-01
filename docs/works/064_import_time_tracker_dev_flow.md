# 064: 開発フローのルールとスキルを time-tracker から輸入する

Issue: なし(連番は最新の Issue / PR 番号 #63 の次)

## 何をしたか

time-tracker(Kizami)の CLAUDE.md の「進め方」と `.claude/skills/` を、このリポジトリ向けに直して取り込んだ。

- 追加: `.claude/skills/review-pr/`、`.claude/skills/sync-main/`、`.claude/skills/cleanup-worktrees/`
- 削除: `.claude/skills/handle-review/`、`.claude/skills/init-branch/`
- 更新: `.claude/skills/create-pr/SKILL.md`(init-branch の記述と、`ScheduleWakeup` で handle-review を回す記述を消し、PR 作成後に review-pr を起動する形にした)
- 更新: `CLAUDE.md`(「Issue Rule」を「進め方」にまとめ、ブランチ・worktree の扱い、マージ後の後片付け、仕様の確認、公式仕様での確認、docs の追従、UI 変更のスクリーンショット、検証コマンドを足した。「Commit & PR Rule」に review-pr の運用を足した)

## 判断

ユーザーに確認して、すべて time-tracker 側に寄せた。

- **レビュー**: handle-review(CodeRabbit と CI の Claude Code Review を待ち、方針をユーザーに確認してから直す)をやめ、review-pr(手元で `/code-review` high → 自動で直して push、最大 5 回、条件がそろえばマージまで自動)にした
- **ブランチ**: init-branch(main に checkout して pull)をやめ、worktree 前提のルールを CLAUDE.md に書いた
- **後片付け**: sync-main と cleanup-worktrees を入れた

このリポジトリに合わせて変えたところ:

- `master` → `main`、`npm` → `pnpm`(`pnpm-lock.yaml`、`pnpm install --frozen-lockfile`)
- DB のマイグレーションの扱い(sync-main の `db:migrate`、review-pr の衝突解消の `src/db/migrations/`)は、DB が無いので外した
- 検証コマンドは CI と同じ `pnpm biome check --no-errors-on-unmatched --files-ignore-unknown=true src/` と `pnpm build`(typecheck・test は無い)
- review-pr の CI の待ち方: 必ず出るチェックを time-tracker の `check` から、`.github/workflows/ci.yml` のジョブ名 `lint` と `build` に変えた。`gh pr checks 52` の実データで jq の絞り込みを確かめた
- 手元の `/code-review` に置き換わるので、CI の Claude Code Review(`.github/workflows/claude-code-review.yml`)はユーザーの判断で消した。`pull_request` のワークフローは PR のブランチ側の定義で走るため、消す前に切ったブランチの PR ではまだ `claude-review` が出る。そのため review-pr で無視するチェックに、CodeRabbit に加えて `claude-review` を残した(待たないし指摘としても読まない)
- `.github/workflows/claude.yml`(`@claude` のメンションで動くもの)はレビューとは別の用途なので残した
- review-pr のマージ後のデプロイ確認を、Vercel のステータスから GitHub Actions の `Build & Deploy`(`deploy.yml`)の実行結果に変えた。`gh run list --workflow deploy.yml --commit <SHA>` で #52 のマージコミットが `success` を返すのを確かめた
- リポジトリの設定でマージ時にリモートのブランチが消える(`deleteBranchOnMerge: true`)ので、review-pr の 7 の説明をそれに合わせた
- 「コミット・ブランチ作成はユーザーから明示的に指示された場合のみ」をやめ、time-tracker と同じく、実装が終わって検証コマンドが通ったら確認なしで create-pr でコミットして PR を出すようにした(ユーザーの判断)。ブランチは進め方に従って切る。review-pr の中のコミット・push・マージも確認なしで行ってよい。main への直コミット禁止は残した。create-pr の description からも「ユーザーの指示がある場合にのみ」を外した

## レビュー(review-pr)で直したこと

- cleanup-worktrees: `.worktrees/<名前>` に直接置いた worktree の中のフォルダを残骸として消しうるのを直した(登録済みの worktree の中は見ない)
- cleanup-worktrees: 同じ名前で切り直したブランチを、昔のマージ済みの PR で「マージ済み」と判定しないよう、PR の head がブランチの先頭と同じものだけを見るようにした
- cleanup-worktrees: `git worktree remove` が ignore された `.env` を黙って消すので、直下に `.env` / `.env.*` がある worktree は残すようにした
- cleanup-worktrees: `origin/main` に含まれるブランチの判定で、常に真になる `rev-list` の条件(使われていないコード)を消した
- sync-main / cleanup-worktrees: メインの checkout のパスを awk の `$2` で取っていて空白で切れるのを、`substr($0, 10)` にした
- sync-main: `pnpm install` が失敗したときに `node_modules` を消すのをやめ、印のファイルで次の実行にやり直すようにした
- `.gitignore` に `.worktrees/` を足した(このマシンでは `.git/info/exclude` で ignore されていただけで、ほかの clone ではメインの checkout が汚れて sync-main が止まる)
- review-pr: 指摘への対応で作業ログの内容が変わるなら同じ push で直す手順を足した
- CLAUDE.md の「コマンドは 1 つずつ」に、スキルに書かれた待ち合わせのスクリプトは例外とする一文を足した
- 直さなかった: 「CodeRabbit をアプリごと止めれば特別扱いが要らない」という指摘。アプリのアンインストールはリポジトリの外の設定でユーザーの判断なので、この PR では time-tracker と同じく無視する形のままにした

2 回目のレビューで直したこと:

- cleanup-worktrees: squash でマージしたブランチは、マージ時にリモートのブランチが消えるので「push していないコミットがある」で必ず残っていた。マージ済みの判定(`origin/main` に含まれるか、head が同じマージ済みの PR があるか)を先にし、push していないかはマージされていないときの説明に回した
- cleanup-worktrees: ブランチ名を `refs/heads/<名前>` で渡すようにした(フォルダやタグと同じ名前で `set -e` のまま止まるのを防ぐ)
- cleanup-worktrees: このスクリプトを呼んだセッションが残骸のフォルダの中にいるときは、そのフォルダのプロセスを止めない・消さない
- cleanup-worktrees: `lsof` が 0 以外を返しても止まらないようにし、`lsof` が無ければ最初に止まるようにした
- review-pr: 本文が空のレビューを飛ばすのを `COMMENTED` だけにした(インラインのコメントだけの Changes requested を見落としてマージしないため)
- review-pr: 100 件を超えたかの判定を、bot を除く前の件数で行うようにした
- create-pr: main にいるときはメインの checkout でブランチを切らず、CLAUDE.md のとおり worktree を切ると直した
- 直さなかった: `lsof` を何度も呼ぶ・`git worktree list` と `gh pr list` を worktree ごとに呼ぶ効率の指摘(worktree は数個で、実行は手動・マージ後に 1 回なので効かない)。review-pr の回数の数え方などをスクリプトにする提案(time-tracker と同じ文章のルールのまま。必要になったら別の PR で)

3 回目のレビューで直したこと:

- CLAUDE.md: Issue なし作業の workid を「その作業の PR 番号(最新の Issue / PR 番号の次)」にした。旧 create-pr にあった、PR 番号と被らない番号を使う決まりが抜けていたため
- cleanup-worktrees: `lsof` の返すパスと比べる前に、フォルダのシンボリックリンクを解決するようにした
- cleanup-worktrees: `git branch -D` が失敗しても、報告して残りの処理を続けるようにした
- cleanup-worktrees: `.env` の確認をサブフォルダまで広げた(`node_modules` と `.git` の中は見ない)
- cleanup-worktrees: フォルダが無い worktree は登録を消すだけでブランチは残すことを SKILL.md に書いた
- review-pr: ほかからの push の取り込みを `git pull --ff-only origin <headRefName>` にした(`--no-track` で切ったブランチには upstream が無い)。push し忘れたローカルのコミットがあれば push してからやり直す手順を足した
- 直さなかった: main から進んでいない worktree を「使っていない」として消すこと(time-tracker と同じく意図した挙動。中でプロセスが動いていれば残る)。review-pr の状態をスクリプトにする提案(2 回目と同じ理由)。CI 待ちのスクリプトの `jq` を `gh --jq` にする提案(`jq` は入っていて、チェックが無いときに `[]` に同じ絞り込みをかけるのに単独の `jq` を使っている)

4 回目のレビューで直したこと:

- cleanup-worktrees: main から進んでいない worktree を消すのは、ブランチの最後の更新(reflog)と worktree の作成(`.git` ファイル)のどちらも 24 時間より前のときだけにした(ユーザーの判断)。別のセッションが作った直後で、そのセッションの cwd が外にあるとプロセスの確認では守れないため。マージ済みの PR があるかを先に見るようにした。捨ての worktree で、作った直後は残り、古くすると消える(dry-run)のを確かめた
- cleanup-worktrees: `find` と `git status` が失敗したときに、`set -e` で止まる・空の出力を「変更なし」と読むのを直した
- `.gitignore` に `.claude/worktrees/` と `.claude/plans/` を足した(`plansDirectory` の計画のファイルや Claude Code の worktree で、メインの checkout が汚れて sync-main が止まるため)
- create-pr: `git push -u origin HEAD` で push すると書いた(`--no-track` で切ったブランチには upstream が無い)。Issue なし作業の workid が作った PR の番号と違ったら直す手順を足した
- review-pr: HEAD と PR の head が違うときに、先に fetch してローカル・リモートのどちらにだけコミットがあるかで場合分けするようにした
- CLAUDE.md: スクリーンショットのコメントの 1 行目を `## Screenshot` にすると書いた(review-pr が人の指摘と見分けるため)
- 直さなかった: review-pr の状態をスクリプトにする提案(2 回目と同じ理由)

5 回目(最後)のレビューで直したこと:

- cleanup-worktrees: 24 時間の判定に使うブランチの更新の日時を、コミットの日時(`%ct`)から reflog の記録の日時(`%gd --date=unix`)にした。古いコミットから切ったばかりのブランチを古いと見ていたため
- cleanup-worktrees: 中に別の worktree(`.claude/worktrees/<名前>` など)がある worktree は残すようにした(`git worktree remove` がそれごと消すため)
- cleanup-worktrees: `.claude/plans` に計画のファイルがある worktree は残すようにした(ignore したので `git worktree remove` が黙って消すため)
- `.gitignore`: `.claude/worktrees/` と `.claude/plans/` を個別に書くのをやめ、`.claude/*` を ignore して `settings.json` と `skills/` だけを追跡するようにした(`scheduled_tasks.lock` など、Claude Code の状態のファイルでメインの checkout が汚れないように)。`settings.local.json` はグローバルの ignore で ignore されていて一度もコミットされていないので、この PR では変えない
- 直さなかった: CI 待ちで `WIP` のチェックを待つこと(PR のタイトルに WIP がある間はマージしないためのチェックなので、待って TIMEOUT で止まるのが正しい)。回数の数え方をスクリプトや隠しマーカーにする提案(2 回目と同じ理由)。`lsof` と `git worktree list` を何度も呼ぶ効率の指摘(2 回目と同じ理由)

レビューは 5 回で打ち切り(review-pr のとおり)。

## 次のステップ

- 次の PR で review-pr を実際に流して、CI の待ちとデプロイの確認が想定どおり動くか確かめる
