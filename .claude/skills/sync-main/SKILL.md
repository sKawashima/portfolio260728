---
name: sync-main
description: PR がマージされた後に、メインの checkout (main) を最新にする。依存 (pnpm install) も変更があれば追従させる。PR のマージを確認したとき、またはユーザーに「マージした」と言われたときに使う
---

# sync-main

マージ後にメインの checkout(`git worktree list` の 1 行目。worktree ではなく元のリポジトリ)を `origin/main` に追従させる。

```bash
bash .claude/skills/sync-main/sync-main.sh
```

スクリプトがやること:

1. メインの checkout が main 以外のブランチにいる、または未コミットの変更がある場合は**何もせずに止まる**(ユーザーの作業を壊さない)。切り替えや stash はしない
2. `git pull --ff-only origin main`。fast-forward できなければ止まる
3. 取り込んだ差分に `pnpm-lock.yaml` があれば(または `node_modules` が無ければ)`pnpm install --frozen-lockfile`。失敗したら `.git/sync-main-install-pending` に印を残して止まり、次の実行では差分が無くてもやり直す(`node_modules` は消さない。一時的な失敗で動いている dev サーバーなどを壊さないため)

本番へのデプロイは main への push で GitHub Actions(`.github/workflows/deploy.yml`)が行うので、このスキルでは触らない。

## 報告

スクリプトの出力をもとに、取り込んだコミット・`pnpm install` を実行したかどうか・止まった場合はその理由をユーザーに伝える。

マージ済みの worktree の片付けは `cleanup-worktrees` スキルで続けて行う。
