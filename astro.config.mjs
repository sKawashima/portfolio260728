import { unified } from '@astrojs/markdown-remark'
import sitemap from '@astrojs/sitemap'
import { defineConfig } from 'astro/config'
import remarkCodeTitle from './src/lib/remark-code-title.mjs'
import remarkLinkCard from './src/lib/remark-link-card.mjs'

export default defineConfig({
  site: 'https://skawashima.com',
  base: '/',
  integrations: [sitemap()],
  vite: {
    build: {
      rollupOptions: {
        output: {
          // 動的ルート([...path]等)由来のアセット名に「..」が含まれると
          // FTPサーバーのパストラバーサル対策で550エラーになるため、ハッシュのみにする
          assetFileNames: '_astro/[hash][extname]',
        },
      },
    },
  },
  markdown: {
    processor: unified({ remarkPlugins: [remarkCodeTitle, remarkLinkCard] }),
    shikiConfig: {
      // サイトはダークモードのみのため単一テーマで色をインラインに焼き込む
      theme: 'github-dark',
    },
  },
})
