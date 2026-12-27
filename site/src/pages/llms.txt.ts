import type { APIRoute } from 'astro';
import { pages } from '../data/pages';
import star from '../../../docs/star.md?raw';
import { origin } from '../data/sources';
import { planned, summary, works } from '../data/status';

export const GET: APIRoute = async () => {
  const docs = (await pages()).map((p) => `- [${p.data.title}](${origin}/${p.id}.md): ${p.data.description}`);
  return new Response(`# Kardio

> A web framework for the Blood language. Every function names what it uses (\`needs\`) and how it can fail (\`fails\`), and \`kardio check\` verifies it.

Kardio is pre-alpha. ${summary} Do not use it in production. TLS is the job of the web server in front of Kardio. Blood's TLS and cryptography are unaudited.

## Works today

${works.map((w) => `- ${w}`).join('\n')}

## Planned, do not call

${planned.map((p) => `- ${p.name}: ${p.what}`).join('\n')}

## Docs

${docs.join('\n')}
- [All pages in one file](${origin}/llms-full.txt)

## Source

- [Repository](https://github.com/dzmitrys-dev/kardio)
- [JSON schemas](https://github.com/dzmitrys-dev/kardio/tree/main/schemas)
- [Specification](https://github.com/dzmitrys-dev/kardio/blob/main/docs/SPEC.md): the target design, not the current state

${star.trimEnd()}
`);
};
