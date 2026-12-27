// Copies documents of the repository into the site, so there is one source of truth.
import { mkdir, readdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, join, posix, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const out = join(root, 'site', 'src', 'content', 'docs', 'docs');
const repo = 'https://github.com/dzmitrys-dev/kardio';
const base = '/kardio/docs';

// source, page, title, sidebar label, description
const pages = [
  ['STABILITY.md', 'stability', 'What can change in Kardio', 'Stability', 'Which parts of Kardio can break, how long a warning lasts, how long a version is supported, and when 1.0 comes.'],
  ['CHANGELOG.md', 'changelog', 'Kardio changelog', 'Changelog', 'What changed for users in each version of Kardio, with breaking changes first.'],
  ['docs/upgrade/README.md', 'upgrade', 'Kardio upgrade guides', 'Upgrade guides', 'How to move to a new version of Kardio: one guide for each version that breaks something, for people and agents.'],
];
for (const file of await readdir(join(root, 'docs', 'upgrade'))) {
  const version = file.match(/^(\d+\.\d+)\.md$/)?.[1];
  if (!version) continue;
  const title = (await readFile(join(root, 'docs', 'upgrade', file), 'utf8')).match(/^# (.+)/)[1];
  pages.push([`docs/upgrade/${file}`, `upgrade/${version.replace('.', '-')}`, title, `To ${version}`, `${title}: what breaks, who is affected, and how to change the code.`]);
}
const pageOf = new Map(pages.map(([source, page]) => [source, page]));

await Promise.all(pages.map(async ([source, page, title, label, description]) => {
  const text = await readFile(join(root, source), 'utf8');
  // A relative link leads to the copied page, or to the file on GitHub.
  const body = text
    .replace(/^# .*\n+/, '')
    .replace(/\]\((?!https?:|#|<)([^)#\s]+)(#[^)]*)?\)/g, (_, target, hash = '') => {
      const path = posix.normalize(posix.join(posix.dirname(source), target));
      return `](${pageOf.has(path) ? `${base}/${pageOf.get(path)}/` : `${repo}/blob/main/${path}`}${hash})`;
    });
  const head = ['---', `title: ${JSON.stringify(title)}`, `description: ${JSON.stringify(description)}`,
    `editUrl: ${repo}/edit/main/${source}`, 'sidebar:', `  label: ${JSON.stringify(label)}`, '---', ''].join('\n');
  const file = join(out, `${page}.md`);
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, `${head}\n${body}`);
}));
console.log(`copied ${pages.length} pages`);
