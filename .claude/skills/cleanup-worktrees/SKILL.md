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

- **マージ済み** — `origin/main` に含まれている、または GitHub の PR がマージ済み(squash でも拾う)
- **使っていない** — `origin/main` から 1 コミットも進んでいない

`git worktree remove` で消し、ローカルのブランチも消す。`git worktree remove` が失敗したもの(lock されているなど)は残して報告し、次へ進む。

## 残す worktree (どれか 1 つでも当たれば消さない)

- このスキルを実行しているセッション自身の worktree
- 中でプロセスが動いている(cwd がその中にある)。別の Claude セッションや dev サーバーが使っている
- 未コミットの変更がある
- どのリモートにも push していないコミットがある
- detached HEAD

## 残骸

`.worktrees/*/*` と `.claude/worktrees/*`(Claude Code が作る worktree の置き場所)にあるのに worktree として登録されていないフォルダ。消えた worktree の中で古いプロセス(`astro dev` など)が cwd を握ったまま動き続け、フォルダを作り直していることがある。

中に `.git` があるフォルダ(3 段下まで)は手で置いた別のリポジトリかもしれないので消さずに報告する。登録済みの worktree を中に含むフォルダも触らない。それ以外は、中のプロセスを SIGTERM で止めてからフォルダを消す。10 秒待っても止まらないプロセスがあれば、そのフォルダは残して報告する(SIGKILL はしない)。

## 報告

スクリプトの出力の `remove` / `keep` / `stop` を、残した理由と一緒にユーザーに伝える。
