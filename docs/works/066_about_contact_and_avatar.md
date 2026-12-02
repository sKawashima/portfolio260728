# About ページに Contact とプロフィール画像を追加

## 何をしたか

- About ページの末尾(Education / Awards / Others の後、Footer の前)に `Contact` セクションを追加した
  - X(`@_sKawashima`)、Facebook(`es.Kawashima`)、メール(`kawashima.shota.tech@gmail.com`)を `dl` で並べる
  - X・Facebook は新しいタブで開き外部リンクアイコンを付ける。メールは `mailto:` で同じタブ
  - データは `src/data/about.ts` の `contacts` に置いた
- 冒頭の外部リンク列(`links`)に Facebook(`https://www.facebook.com/es.Kawashima`)を追加し、X → Facebook → GitHub → note → Qiita の順に並べ替えた
- 冒頭の名前の左に丸いプロフィール画像を置いた
  - X のプロフィール画像(400x400)と同じものを `src/assets/profile.jpg` に保存し、`astro:assets` の `Image` で webp・1x/2x に変換して表示する
  - PC は 88px、640px 以下は 64px(最初 120px にしたが、ユーザーの指摘で小さくした)。枠線はアクセント色

## 判断

- 配置・メールアドレス・Facebook を外部リンクにも載せるかはユーザーに確認して決めた
- 画像の見せ方は「いい感じに」と任されたので、名前の横に丸アイコンとして置いた
