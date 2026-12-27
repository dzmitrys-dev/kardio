import { getEntry } from 'astro:content';

const order = ['docs', 'docs/quickstart', 'docs/project-structure', 'docs/contracts', 'docs/testing', 'docs/commands', 'docs/agents', 'docs/security', 'docs/status', 'docs/stability', 'docs/upgrade', 'docs/changelog'];

/** Docs pages in reading order. */
export const pages = async () =>
  Promise.all(order.map(async (id) => {
    const page = await getEntry('docs', id);
    if (!page) throw new Error(`docs page not found: ${id}`);
    return page;
  }));
