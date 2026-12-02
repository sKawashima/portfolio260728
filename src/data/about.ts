// About ページのデータ。年月は "YYYY-MM" 形式、end 省略時は現在まで。
// 在籍期間は start と end の両方の月を含めて数える。並び順は自由(表示時に開始月で並べ替える)。

import { blogYearMonth } from '../lib/blog'

export type RoleKind = 'design' | 'frontend' | 'management' | 'product'

export interface CareerRow {
  org: string
  note?: string
  sub?: boolean
  start: string
  end?: string
  kind: RoleKind
  role: string
  summary?: string
}

export const roleLabels: Record<RoleKind, string> = {
  design: 'Design',
  frontend: 'Frontend',
  management: 'Management',
  product: 'Product',
}

export const career: CareerRow[] = [
  {
    org: '株式会社みんなのウェディング',
    start: '2019-04',
    end: '2020-06',
    kind: 'design',
    role: 'UIデザイナー',
  },
  {
    org: '株式会社くふうカンパニー',
    note: '旧 株式会社Zaim / 出向',
    sub: true,
    start: '2019-08',
    end: '2020-06',
    kind: 'design',
    role: 'UIデザイナー',
    summary: '家計簿データを可視化する「Zaim トレンド」の企画・デザイン・実装',
  },
  {
    org: '株式会社DaVinciStudio',
    note: 'グループ内転籍',
    start: '2020-06',
    end: '2023-05',
    kind: 'frontend',
    role: 'フロントエンドエンジニア',
    summary: '振り返りと成長を促すタイムマネジメントツールの企画提案・開発など',
  },
  {
    org: '株式会社くふうカンパニー',
    note: '旧 株式会社くふうAIスタジオ / グループ内転籍',
    start: '2023-05',
    end: '2024-09',
    kind: 'frontend',
    role: 'フロントエンドエンジニア',
    summary:
      'Zaim トレンドサイン、結婚式場向けアンケート分析ツールのUX設計・実装など',
  },
  {
    org: '株式会社ハウテレビジョン',
    start: '2024-10',
    end: '2026-07',
    kind: 'management',
    role: 'PdM / PjM / EM',
    summary:
      'Q&Aサービス mond のPdM・EM。決済を含む「有料回答」機能を提案からリリースまで推進',
  },
  {
    org: '株式会社Everforth',
    start: '2026-08',
    kind: 'product',
    role: 'プロダクトエンジニア',
    summary: 'プロダクトエンジニア・エクスペリエンスデザイナー',
  },
]

// X と Facebook は冒頭のリンク列と Contact の両方に出すので、アカウント名と URL はここで 1 回だけ書く。
// 表示名(label)は 2 か所で別々に決められるよう共有しない
const xHandle = '_sKawashima'
const xHref = `https://x.com/${xHandle}`
const facebookHandle = 'es.Kawashima'
const facebookHref = `https://www.facebook.com/${facebookHandle}`
const mail = 'kawashima.shota.tech@gmail.com'

export const links = [
  { label: 'X', href: xHref },
  { label: 'Facebook', href: facebookHref },
  { label: 'GitHub', href: 'https://github.com/sKawashima' },
  { label: 'note', href: 'https://note.com/_shiba' },
  { label: 'Qiita', href: 'https://qiita.com/sKawashima' },
]

// mailto: 以外は外部サイトとして扱う(新しいタブで開き、外部リンクアイコンを付ける)。links と contacts で共通
export const isExternal = (href: string) => !href.startsWith('mailto:')

// 連絡先
export const contacts = [
  { label: 'X', value: `@${xHandle}`, href: xHref },
  { label: 'Facebook', value: facebookHandle, href: facebookHref },
  { label: 'Mail', value: mail, href: `mailto:${mail}` },
]

export const skills = [
  {
    tier: '5年以上',
    items: [
      'TypeScript',
      'Node.js',
      'React',
      'Next.js',
      'NestJS',
      'Sass',
      'Figma',
    ],
  },
  { tier: '3年以上', items: ['Vue.js', 'BigQuery'] },
  {
    tier: 'その他',
    items: [
      'Nuxt.js',
      'GraphQL',
      'Ruby on Rails',
      'React Native',
      'Electron',
      'Flutter',
      'Python3',
      'PHP',
      'MySQL',
      'Prisma',
      'Drizzle',
      'GCP',
      'AWS',
    ],
  },
  {
    tier: 'デザイン',
    items: ['UXデザイン', 'UIデザイン', 'グラフィックデザイン'],
  },
]

export interface FactItem {
  date: string
  label: string
  link?: { label: string; href: string }
}

export const education: FactItem[] = [
  {
    date: '2019.03',
    label: '公立はこだて未来大学大学院 メディアデザイン領域 修了',
    link: {
      label: '研究概要',
      href: 'https://yanagilab-archive.com/researchs/kawashima',
    },
  },
  {
    date: '2017.03',
    label:
      '公立はこだて未来大学 システム情報科学部 情報アーキテクチャ学科 卒業',
  },
]

export const awards: FactItem[] = [
  { date: '2025.07', label: '株式会社Howtelevision Award 中途新人賞' },
  {
    date: '2019.07',
    label: 'ハッカソン SPAJAM2019 チーム全国優勝（サーバーサイド担当）',
    link: {
      label: '詳細',
      href: 'https://history.spajam.jp/2019/final/result/',
    },
  },
  {
    date: '2018',
    label: 'ハッカソン SPAJAM2018 地域予選 優秀賞',
    link: { label: '詳細', href: 'https://www.fun.ac.jp/1138/' },
  },
  {
    date: '2018',
    label: 'OGIS-RI Software Challenge Award 審査員特別賞',
    link: { label: '詳細', href: 'https://www.fun.ac.jp/30638/' },
  },
]

export const certifications: FactItem[] = [
  {
    date: '2026.10',
    label: 'ルービックキューブ 最小手数競技 30手（WCA公式記録 / 国内上位32%）',
    link: {
      label: '詳細',
      href: 'https://www.worldcubeassociation.org/persons/2025KAWA14',
    },
  },
  { date: '2024.08', label: '将棋 アマチュア初段' },
  { date: '2012', label: '剣道 二段' },
]

export const hobbies = [
  '将棋',
  'ルービックキューブ',
  '個人開発',
  '料理',
  'コーヒードリップ',
  '作曲',
  '演奏',
]

// "YYYY-MM" を月数に変換
export const toMonth = (ym: string): number => {
  const [y, m] = ym.split('-').map(Number)
  return y * 12 + (m - 1)
}

// ビルドは UTC の CI で走るので、日本時間の年月で「現在」を決める
export const nowMonth = (): number => {
  const { year, month } = blogYearMonth(new Date())
  return toMonth(`${year}-${month}`)
}
