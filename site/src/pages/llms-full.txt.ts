import type { APIRoute } from 'astro';
import { pages } from '../data/pages';
import { toMarkdown } from '../data/sources';

export const GET: APIRoute = async () =>
  new Response((await pages()).map((p) => toMarkdown(p.data.title, p.body ?? '')).join('\n'));
