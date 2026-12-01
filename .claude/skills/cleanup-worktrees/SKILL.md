---
name: cleanup-worktrees
description: マージ済み・使っていない git worktree と、消えた worktree の残骸フォルダ (古いプロセスが握っているもの) を片付ける。PR のマージ後に sync-main と続けて使う。ユーザーに worktree の掃除を頼まれたときにも使う
---

# cleanup-worktrees

まず `--dry-run` で消すものと残すものを確かめてから、本番で流す。

```bash
bash .claude/skills/cleanup-worktrees/cleanup-worktrees.sh --dry-run
bash .claude/skills/cleanup-worktrees/cleanup-worktrees.sh
```

## 消す worktree

`git worktree list` に登録された worktree(メインの checkout を除く)のうち、ブランチが次のどちらかのもの:

- **マージ済み** — `origin/main` に含まれている、または GitHub の PR がマージ済み(squash でも拾う。PR の head がブランチの先頭と同じもの)。PR は head がこのブランチの先頭と同じものだけを見る(同じ名前で切り直したブランチを、昔のマージ済みの PR で消さないため)
- **使っていない** — マージ済みの PR は無いが `origin/main` に含まれている(1 コミットも進んでいない、または直接 main に入った)。ただし、ブランチの最後の更新(reflog の記録の日時。コミットの日時ではない)か worktree の作成(`.git` ファイル)が 24 時間以内なら残す。別のセッションが作った直後で、そのセッションの cwd が worktree の外にある(プロセスの確認で守れない)ものを消さないため

`git worktree remove` で消し、ローカルのブランチも消す(`git branch -D` が失敗しても、報告して続ける)。フォルダがもう無い worktree は、`git worktree prune` で登録を消すだけで、ブランチは消さない(マージ済みかを確かめていないため。要るなら手で消す)。`git worktree remove` が失敗したもの(lock されているなど)は残して報告し、次へ進む。

## 残す worktree (どれか 1 つでも当たれば消さない)

- このスキルを実行しているセッション自身の worktree
- 中でプロセスが動いている(cwd がその中にある)。別の Claude セッションや dev サーバーが使っている
- 未コミットの変更がある
- 中に別の worktree(`.claude/worktrees/<名前>` など)がある。`git worktree remove` はそれごと消すため
- `.claude/plans` に計画のファイルがある(ignore しているので、`git worktree remove` が黙って消すため)
- 中に ignore された `.env` / `.env.*` がある(サブフォルダも見る。`node_modules` と `.git` の中、`.env.example` は除く)。`git worktree remove` は ignore されたファイルを黙って消すため
- マージされていない(push していないコミットがあるものも、ここで残る。マージ済みの判定は、`origin/main` に含まれているか、マージ済みの PR の head がブランチの先頭と同じかで行うので、push していないコミットがあれば当たらない)
- detached HEAD

## 残骸

`.worktrees/*/*` と `.claude/worktrees/*`(Claude Code が作る worktree の置き場所)にあるのに worktree として登録されていないフォルダ。消えた worktree の中で古いプロセス(`astro dev` など)が cwd を握ったまま動き続け、フォルダを作り直していることがある。

中に `.git` があるフォルダ(3 段下まで)は手で置いた別のリポジトリかもしれないので消さずに報告する。登録済みの worktree を中に含むフォルダと、登録済みの worktree の中のフォルダ(`.worktrees/<名前>` に直接置いた worktree の `src` など)も触らない。それ以外は、中のプロセスを SIGTERM で止めてからフォルダを消す。10 秒待っても止まらないプロセスがあれば、そのフォルダは残して報告する(SIGKILL はしない)。このスクリプトを呼んだセッション自身がその中にいるフォルダも残す。

`lsof` が無い環境では、中で動いているプロセスを確かめられないので何もせずに止まる。

## 報告

スクリプトの出力の `remove` / `keep` / `stop` を、残した理由と一緒にユーザーに伝える。
