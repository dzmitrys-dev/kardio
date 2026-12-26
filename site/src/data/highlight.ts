import { createHighlighter } from 'shiki';
import grammar from './blood.tmLanguage.json';
import { makeTheme } from './code-theme.mjs';

// Placeholder colors, swapped for CSS variables so one render works in both themes.
const marks = { bg: '#000001', ink: '#000002', soft: '#000003', quiet: '#000004', fail: '#000005' };
const theme = makeTheme('kardio-vars', 'dark', marks);
const highlighter = await createHighlighter({ langs: [grammar as never, 'sql'], themes: [theme as never] });

export const highlight = (code: string, lang: string) =>
  highlighter.codeToHtml(code, {
    lang: ['blood', 'sql'].includes(lang) ? lang : 'text',
    theme: 'kardio-vars',
    colorReplacements: {
      '#000001': 'transparent',
      '#000002': 'var(--c-ink)',
      '#000003': 'var(--c-soft)',
      '#000004': 'var(--c-quiet)',
      '#000005': 'var(--c-fail)',
    },
  });
