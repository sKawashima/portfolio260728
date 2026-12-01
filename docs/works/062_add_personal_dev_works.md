# 個人開発プロダクト4件を Works に追加

## 何をしたか

`src/content/works/` に以下の4件を追加した。サムネイルは各サイトのログイン前Topページを Playwright でフルページキャプチャ（幅1440px・2x）したもの。基本はライトモードで撮り、Macro Coacher だけはレビューでの指示によりダークモードで撮った。

| ファイル | タイトル | リポジトリ | 初デプロイ |
| --- | --- | --- | --- |
| `fmc-logger.md` | FMC Logger | `sKawashima/fmc-logger` | 2025-06-29 |
| `refkura.md` | Refkura | `sKawashima/reference-for-creative` | 2026-09-28 |
| `lol-macro-coacher.md` | Macro Coacher | `sKawashima/lol-macro-coacher` | 2026-10-02 |
| `kizami.md` | Kizami | `sKawashima/time-tracker` | 2026-11-17 |

## 調査結果

| リポジトリ | 作成 | コミット数 | 主な動き |
| --- | --- | --- | --- |
| fmc-logger | 2023-08-02 | 約2,080 | 2023-08〜09 に集中開発、2024〜2025 は断続的。2025-08〜10 と 2026-08〜09 に大きな山 |
| reference-for-creative | 2026-09-28 | 148 | 2026-09 に集中開発、2026-09-30 に Refkura へ改名、11月に LP 追加 |
| lol-macro-coacher | 2026-09-24 | 373 | lol-jg-reporter から切り出し。10月がピーク、現在 MVP 仕上げ中 |
| time-tracker | 2026-11-13 | 537 | 11月の約2週間で集中開発 |

## 判断

- 初デプロイ日の根拠
  - Vercel 側のデプロイ履歴は保持期限で古いものが消えているため、GitHub の deployments API（Vercel 連携が記録する Production デプロイ）の最古を採用した
  - fmc-logger は 2023-09 から `production` ブランチへの git-pr-release 運用があったが、ホスティング先の記録がない。Vercel プロジェクト作成日・最古の Production デプロイ・`migrate:deploy` スクリプト追加（PR #429）がいずれも 2025-06-29 で揃うため、これを初デプロイとした
  - time-tracker（Kizami）は GitHub に deployments の記録がなく、Vercel プロジェクト `kizami` の作成日と最古の Production デプロイ（2026-11-17）を採用した
- `date`（制作時期）と `sortDate` は初デプロイ日、`period`（制作期間）は開発開始〜継続開発中とした
- lol-macro-coacher のタイトルはサイト上の表記に合わせて「Macro Coacher」とした
- main で Works の表記ルールが変わっていた（f074662: タイトルは「名前＋媒体」、genres は担当タグ）ため、CI の build が落ちた。main を取り込み、タイトルを「〇〇 Webアプリ」、genres を「企画・提案 / デザイン / 開発」に合わせた
- いずれもコントリビューターは本人のみ（bot 除く）のため活動人数は1人

## 次のステップ（任意）

- Refkura の本番 URL が独自ドメイン等に変わったら `link` を更新する
- サイトのデザインが大きく変わったらサムネイルを撮り直す
