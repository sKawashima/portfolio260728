// About ページのデータ。年月は "YYYY-MM" 形式、end 省略時は現在まで。

export type RoleKind =
  | 'design'
  | 'frontend'
  | 'management'
  | 'product'
  | 'unknown'

export interface Segment {
  start: string
  end?: string
  kind: RoleKind
  label?: string
}

export interface CareerRow {
  org: string
  note?: string
  sub?: boolean
  segments: Segment[]
  summary?: string
}

export const roleLabels: Record<Exclude<RoleKind, 'unknown'>, string> = {
  design: 'Design',
  frontend: 'Frontend',
  management: 'Management',
  product: 'Product',
}

export const career: CareerRow[] = [
  {
    org: '株式会社みんなのウェディング',
    segments: [
      {
        start: '2019-04',
        end: '2020-06',
        kind: 'design',
        label: 'UIデザイナー',
      },
    ],
  },
  {
    org: '株式会社くふうカンパニー',
    note: '旧 株式会社Zaim / 出向',
    sub: true,
    segments: [
      {
        start: '2019-08',
        end: '2020-06',
        kind: 'design',
        label: 'UIデザイナー',
      },
    ],
    summary: '家計簿データを可視化する「Zaim トレンド」の企画・デザイン・実装',
  },
  {
    org: '株式会社DaVinciStudio',
    note: 'グループ内転籍',
    segments: [
      { start: '2020-06', end: '2021-06', kind: 'unknown' },
      {
        start: '2021-06',
        end: '2023-05',
        kind: 'frontend',
        label: 'フロントエンドエンジニア',
      },
    ],
    summary: '振り返りと成長を促すタイムマネジメントツールの企画提案・開発など',
  },
  {
    org: '株式会社くふうカンパニー',
    note: '旧 株式会社くふうAIスタジオ / グループ内転籍',
    segments: [
      {
        start: '2023-05',
        end: '2024-09',
        kind: 'frontend',
        label: 'フロントエンドエンジニア',
      },
    ],
    summary:
      'Zaim トレンドサイン、結婚式場向けアンケート分析ツールのUX設計・実装など',
  },
  {
    org: '株式会社ハウテレビジョン',
    segments: [
      {
        start: '2024-10',
        end: '2026-07',
        kind: 'management',
        label: 'PdM / PjM / EM',
      },
    ],
    summary:
      'Q&Aサービス mond のPdM・EM。決済を含む「有料回答」機能を提案からリリースまで推進',
  },
  {
    org: '株式会社Everforth',
    segments: [
      { start: '2026-08', kind: 'product', label: 'プロダクトエンジニア' },
    ],
    summary: 'プロダクトエンジニア・エクスペリエンスデザイナー',
  },
]

export const links = [
  { label: 'GitHub', href: 'https://github.com/sKawashima' },
  { label: 'X', href: 'https://x.com/_sKawashima' },
  { label: 'note', href: 'https://note.com/_shiba' },
  { label: 'Qiita', href: 'https://qiita.com/sKawashima' },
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
]

// "YYYY-MM" を月数に変換
export const toMonth = (ym: string): number => {
  const [y, m] = ym.split('-').map(Number)
  return y * 12 + (m - 1)
}

export const nowMonth = (): number => {
  const d = new Date()
  return d.getFullYear() * 12 + d.getMonth()
}
