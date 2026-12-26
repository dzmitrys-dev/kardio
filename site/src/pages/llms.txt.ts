import type { APIRoute } from 'astro';
import { pages } from '../data/pages';
import { origin } from '../data/sources';
import { planned, works } from '../data/status';

export const GET: APIRoute = async () => {
  const docs = (await pages()).map((p) => `- [${p.data.title}](${origin}/${p.id}.md): ${p.data.description}`);
  return new Response(`# Kardio

> A full-stack web framework for the Blood language. Every function names what it uses (\`needs\`) and how it can fail (\`fails\`), and \`kardio check\` verifies it.

Kardio is pre-alpha. An app can be created, checked and tested, but not served: there is no HTTP server yet. Do not use it in production. TLS is the job of the web server in front of Kardio. Blood's TLS and cryptography are unaudited.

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
`);
};
