# @astrojs/rss・@astrojs/sitemap を上げて Dependabot アラートを解消する

Dependabot のセキュリティアラートが 3 件残っていた。どれも `@astrojs/rss` / `@astrojs/sitemap` が古い版を入れている間接依存だった。

| アラート | パッケージ | 重大度 | 元の版 | 直る版 | 入れていたもの |
|---|---|---|---|---|---|
| #27 | zod | high | 4.4.3 | 4.6.6 | `@astrojs/rss` 4.0.19・`@astrojs/sitemap` 3.7.3 |
| #33 | fast-xml-parser | medium | 5.10.1 | 5.12.1 | `@astrojs/rss` 4.0.19 |
| #28 | fast-xml-parser | low | 5.10.1 | 5.12.0 | `@astrojs/rss` 4.0.19 |

## 何をしたか

- `package.json` / `pnpm-lock.yaml`
  - `@astrojs/rss`: `^4.0.19` → `^4.0.20` (依存が zod `^4.6.7`・fast-xml-parser `^5.12.1` になった)
  - `@astrojs/sitemap`: `^3.7.3` → `^3.7.7` (依存が zod `^4.6.7` になった)
- 更新後、lockfile の zod は 4.6.7 だけ、fast-xml-parser は 5.12.1 だけになった (`pnpm why` で確認)

## 判断

- `pnpm.overrides` で間接依存だけ上げる方法もあるが、上流の新しい版がすでに直した範囲を要求しているので、直接依存を上げるほうが素直で後に残るものも無い。
- 2 つとも 2026-12-01 公開で、pnpm の `minimumReleaseAge` を満たしている。この repo では設定しておらず、pnpm の既定値 (1440 分 = 1 日。[pnpm の設定のドキュメント](https://pnpm.io/settings/dependency-resolution)) が効いている。
- `@astrojs/sitemap` 3.7.7 は中の `sitemap` パッケージを 9 系から 10 系に上げているので、出力を比べて確かめた。

## 確認

- `pnpm biome check ...` と `pnpm build` が通ること
- 更新前後で `dist/sitemap-index.xml`・`dist/sitemap-0.xml`・`dist/blog/atom.xml` が完全に一致すること

UI の見た目は変わらないため、スクリーンショットは付けていない。
