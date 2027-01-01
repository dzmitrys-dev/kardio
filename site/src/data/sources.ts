// Every code sample and command output on the site comes from here:
// files of the demo app (checked by `kardio check`) or recordings of the real CLI.
import contract from '../recorded/contract.json';
import db from '../recorded/db.json';
import help from '../recorded/help.json';
import created from '../recorded/new.json';
import dev from '../recorded/dev.json';
import orders from '../recorded/orders.json';
import { planned, works } from './status';

const files = import.meta.glob(
  ['../../demo/shop/**/*.{blood,toml,sql}'],
  { query: '?raw', import: 'default', eager: true },
) as Record<string, string>;

export interface Sample { title: string; lang: string; code: string }

function need<T>(value: T | undefined, what: string): T {
  if (value === undefined) throw new Error(`site sample not found: ${what}`);
  return value;
}

export function demoFile(path: string): string {
  return need(files[`../../demo/shop/${path}`], path).trimEnd();
}

/** One `test "..." { ... }` block from a demo test file. */
export function demoTest(file: string, name: string): string {
  const source = demoFile(file);
  const start = source.indexOf(`test "${name}"`);
  if (start < 0) throw new Error(`site sample not found: test "${name}"`);
  return source.slice(start, source.indexOf('\n}', start) + 2);
}

/** The `check --json` result with these names removed from the contract. */
export function checkWithout(...missing: string[]) {
  const mask = contract.names.reduce((m, [, name], i) => (missing.includes(name!) ? m : m | (1 << i)), 0);
  return need((contract.states as Record<string, unknown>)[mask], `contract state ${mask}`);
}

export function sample(props: Record<string, string>): Sample {
  if (props.file) {
    const lang = props.file.split('.').pop()!;
    return { title: props.file, lang, code: demoFile(props.file) };
  }
  if (props.test) {
    return { title: 'tests/order_tests.blood', lang: 'blood', code: demoTest('tests/order_tests.blood', props.test) };
  }
  if (props.help) {
    const texts = help.commands as Record<string, string>;
    return { title: '', lang: 'text', code: need(texts[props.help], `help ${props.help}`).trimEnd() };
  }
  if (props.db) {
    const step = props.db as keyof typeof db;
    return { title: '', lang: step === 'patch' ? 'diff' : 'text', code: need(db[step], `db ${step}`).trimEnd() };
  }
  if (props.without) {
    return { title: 'kardio check --json', lang: 'json', code: JSON.stringify(checkWithout(...props.without.split(' ')), null, 2) };
  }
  if (props.dev) {
    const step = props.dev as keyof typeof dev;
    return { title: '', lang: 'json', code: JSON.stringify(dev[step], null, 2) };
  }
  if ('tree' in props) {
    return { title: '', lang: 'text', code: created.files.map((f) => f.path).join('\n') };
  }
  throw new Error(`unknown sample: ${JSON.stringify(props)}`);
}

/** Turn an MDX page into plain Markdown for agents. */
export function toMarkdown(title: string, body: string): string {
  const text = body
    .replace(/^import .*\n/gm, '')
    .replace(/<Show([^>]*)\/>/g, (_, raw: string) => {
      const props = Object.fromEntries([...raw.matchAll(/([a-z]+)(?:="([^"]*)")?/g)].map((m) => [m[1]!, m[2] ?? '']));
      const { title: name, lang, code } = sample(props);
      return `${name ? `\`${name}\`\n\n` : ''}\`\`\`${lang}\n${code}\n\`\`\``;
    })
    .replace(/<Works \/>/g, () => works.map((w) => `- ${w}`).join('\n'))
    .replace(/<Planned \/>/g, () => planned.map((p) => `- **${p.name}.** ${p.what}`).join('\n'))
    .replace(/\]\(\/kardio\//g, `](${origin}/`)
    .trim();
  return `# ${title}\n\n${text}\n`;
}

export const origin = 'https://dzmitrys-dev.github.io/kardio';
export { orders };
