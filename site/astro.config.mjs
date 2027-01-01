import { readFileSync } from 'node:fs';
import starlight from '@astrojs/starlight';
import { defineConfig } from 'astro/config';
import { slabTheme } from './src/data/code-theme.mjs';

const blood = JSON.parse(readFileSync(new URL('./src/data/blood.tmLanguage.json', import.meta.url), 'utf8'));
const base = '/kardio';

export default defineConfig({
  site: 'https://dzmitrys-dev.github.io',
  base,
  trailingSlash: 'always',
  integrations: [
    starlight({
      title: 'Kardio',
      description: 'A web framework for Blood where every function names what it needs and how it can fail.',
      logo: {
        light: './src/assets/kardio-logo-on-light.svg',
        dark: './src/assets/kardio-logo-on-dark.svg',
        replacesTitle: true,
      },
      favicon: '/favicon.svg',
      customCss: ['./src/styles/fonts.css', './src/styles/tokens.css', './src/styles/docs.css'],
      components: { ThemeProvider: './src/components/ThemeProvider.astro' },
      routeMiddleware: './src/route-data.ts',
      social: [{ icon: 'github', label: 'GitHub', href: 'https://github.com/dzmitrys-dev/kardio' }],
      editLink: { baseUrl: 'https://github.com/dzmitrys-dev/kardio/edit/main/site/' },
      head: [
        { tag: 'meta', attrs: { property: 'og:image', content: `https://dzmitrys-dev.github.io${base}/og.png` } },
        { tag: 'link', attrs: { rel: 'apple-touch-icon', href: `${base}/apple-touch-icon.png` } },
        { tag: 'link', attrs: { rel: 'describedby', type: 'text/plain', href: `${base}/llms.txt` } },
      ],
      expressiveCode: {
        themes: [slabTheme],
        useStarlightUiThemeColors: false,
        shiki: { langs: [blood] },
        styleOverrides: {
          borderRadius: '0',
          borderWidth: '0',
          codeBackground: 'var(--code-bg)',
          frames: {
            shadowColor: 'transparent',
            editorBackground: 'var(--code-bg)',
            terminalBackground: 'var(--code-bg)',
            editorTabBarBackground: 'transparent',
            editorActiveTabBackground: 'var(--code-bg)',
            editorActiveTabForeground: '#ffffff',
            editorActiveTabIndicatorTopColor: 'transparent',
            editorActiveTabIndicatorBottomColor: 'transparent',
            editorTabBarBorderBottomColor: 'transparent',
          },
        },
        defaultProps: { overridesByLang: { 'sh,text': { frame: 'none' } } },
      },
      sidebar: [
        { label: 'Start', items: ['docs', 'docs/quickstart', 'docs/project-structure'] },
        { label: 'Use', items: ['docs/contracts', 'docs/testing', 'docs/database', 'docs/dev', 'docs/commands', 'docs/agents'] },
        { label: 'Know the limits', items: ['docs/security', 'docs/status'] },
        { label: 'Versions', items: ['docs/stability', 'docs/upgrade', 'docs/changelog'] },
      ],
    }),
  ],
});
