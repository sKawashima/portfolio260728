# ライトモードを廃止してダークモードのみにする

## 何をしたか

- `src/styles/tokens.css`
  - `:root` のカラートークンをダーク配色の値に置き換え、`color-scheme: dark` を追加
  - `prefers-color-scheme` / `[data-theme]` による切り替えブロックと、Shiki のライト/ダーク切り替え CSS を削除
- `astro.config.mjs`
  - Shiki を `themes` (light/dark) + `defaultColor: false` から単一テーマ `theme: 'github-dark'` に変更
- `src/layouts/Layout.astro`
  - `localStorage` からテーマを復元するインラインスクリプトを削除
  - `<meta name="color-scheme" content="dark">` を追加
- `src/components/ThemeToggle.astro` を削除し、`SiteHeader.astro` からトグルと `.right` ラッパーを除去

## 判断

- Shiki は単一テーマにすると色がインラインスタイルで出力されるため、CSS 変数経由で色を当てる仕組み（#52 で入れたもの）は不要になり削除した。トークンごとに背景が塗られる問題も発生しない（`pre` にのみ `background-color` が付く）。
- `color-scheme: dark` を指定し、スクロールバーやフォーム部品などブラウザ標準 UI もダーク表示に揃えた。
- 以前トグルで保存された `localStorage` の `theme` キーは参照しなくなるだけなので、移行処理は入れていない。

## 確認

- `pnpm build` が成功すること
- ビルド結果のコードブロックが `github-dark` の配色（`background-color:#24292e`）で出力されること
