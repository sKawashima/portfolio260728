# astro・sharp を最新版に上げる

Dependabot の PR #60 (astro 7.2.8 / sharp 0.35.4) が古くなっていたため、閉じて最新版で上げ直した。

## 何をしたか

- `package.json` / `pnpm-lock.yaml`
  - `astro`: `^7.1.4` → `^7.4.13`
  - `sharp`: `^0.35.3` → `^0.35.6`
  - `@astrojs/markdown-remark`: `^7.2.1` → `^7.3.10` (astro 7.4 の peer 依存が `^7.3.0` を要求するため)
  - `engines.node` に `>=22.23.4` を書いた (astro 7.4.13 の必要な版。手元で必要な Node がわかるようにする)
- `astro.config.mjs`
  - 非推奨になった `markdown.remarkPlugins` を、`@astrojs/markdown-remark` の `unified()` を使う `markdown.processor` に移した

```js
markdown: {
  processor: unified({ remarkPlugins: [remarkCodeTitle, remarkLinkCard] }),
  ...
}
```

- `.github/workflows/ci.yml` / `deploy.yml`
  - `actions/setup-node` に `check-latest: true` を足した。astro 7.4.13 は起動時に Node `>=22.23.4` を確かめて止まる (7.1 までは 22.12 以上で動いた) ため、ランナーにキャッシュされた古い 22.x を使わないようにする

## 判断

- 作業時点の最新は astro 7.4.14 だったが、公開から 1 日経っておらず、pnpm 11 の `minimumReleaseAge` に引っかかった。`pnpm add` は対象外リスト (`minimumReleaseAgeExclude`) を `pnpm-workspace.yaml` に自動で足して通そうとしたが、サプライチェーン対策を弱めることになるので取り消し、チェックを通る 7.4.13 にした。
- PR #60 の CI が落ちていた原因も同じ `ERR_PNPM_MINIMUM_RELEASE_AGE_VIOLATION` で、コードの問題ではなかった。
- `@astrojs/rss` / `@astrojs/sitemap` は peer 依存の問題が無いので今回は触っていない。

## 確認

- `pnpm peers check` で peer 依存の問題が無いこと
- `pnpm biome check ...` と `pnpm build` が通り、非推奨の警告が出ないこと
- 設定の書き換え前後でビルド結果 (`dist/`) が完全に一致すること
- main (astro 7.1.4) のビルド結果と比べ、HTML の差分が `<meta name="generator">` のバージョン表記だけであること
- main では出力されていた元画像 (png/jpg) 16 個が出力されなくなったが、どのページからも参照されていないファイルで、表示に使う webp はすべて残っていること
  - これまでも `deploy.yml` の「Remove unreferenced original images」がアップロード前に消していたので、サーバーには上がっておらず、本番で変わるファイルは無い。このステップは今は何も消さないが、再び出るようになったときの備えとして残し、コメントだけ今の動きに合わせた

UI の見た目は変わらないため、スクリーンショットは付けていない。
