---
name: create-pr
description: 作業ブランチの変更を適切にcommit・pushし、ghコマンドでPRを作成する。作成後は review-pr スキルでレビューからマージまで進める。実装が終わり、検証コマンド（biome check と build）が通ったら確認なしで使う。ユーザーに「PRを作って」「PR出して」と言われたときにも使う。
---

今いる作業ブランチで進める（ブランチの扱いは CLAUDE.md の「進め方」に従う。main にいるときは、メインの checkout でブランチを切らず、「進め方」のとおり worktree を切ってそこで進める）
適切なグループごとに commit する
commit message は冒頭にその変更に合うemojiを入れて英語で作る
`git push -u origin HEAD` で push してから gh コマンドでPRを作成する(`--no-track` で切ったブランチには upstream が無いので `-u` を付ける)
コマンドは1つずつ実行する
説明文は日本語で作成する
Issueからタスクを実装してCloseできる場合、PRの説明文の「なぜやるか」セクションに「Resolves #Issue番号」と記載する
保留タスクなどで新しいIssueを作成する場合は、作成前に必ず `gh issue list` 等で既存Issueと重複がないか確認する。重複があれば新規作成せず既存Issueを参照・追記する

作業ログ（`docs/works/`）は PR を出す前に作ってコミットに含める。workid は CLAUDE.md の「Work Logging Rule」に従う。

Issue なし作業で、作業ログの workid が作成した PR の番号と違った(ほかの PR が先にできたなど)ときは、ファイル名と見出しの番号を PR 番号に直してコミット・push する。

PR作成後、続けて `review-pr` スキルを PR 番号で起動し、レビュー・指摘への対応・マージまで進める。

テンプレ

## なぜやるか

## やったこと

## やってないこと
