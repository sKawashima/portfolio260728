---
title: "Macro Coacher Webアプリ"
genres: [
  { name: "企画・提案", type: "proposal" },
  { name: "デザイン", type: "design" },
  { name: "開発", type: "development" }
]
activity: "個人開発"
memberCount: "1人"
role: "企画 / デザイン / 開発全般"
period: "2026年9月〜（継続開発中）"
date: "2026年10月"
sortDate: "2026-10-02"
technologies: "Next.js / TypeScript / Drizzle ORM / Neon / Better Auth / Vercel Workflows / Claude API / Riot API"
thumbnail: "./images/lol-macro-coacher.png"
link: "https://lol-macro-coacher.vercel.app/"
---

League of Legends のマクロ（試合全体の動き）を振り返るコーチングサービス。Riot API から試合データを取得して指標を計算し、コーチ方針を与えた Claude が1試合ごとの振り返りレポートを書く。

ローカルで使っていた自作ツール lol-jg-reporter から機能を切り出し、ユーザー登録・無料枠つきの公開Webサービスとして作り直した。
