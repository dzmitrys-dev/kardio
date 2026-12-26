import recorded from '../recorded/contract.json';

export const NAMES = recorded.names as [kind: 'needs' | 'fails', name: string][];
export const WHOLE = (1 << NAMES.length) - 1;

/** What the page needs from each recorded check: its first diagnostic. */
export const states = Object.fromEntries(
  Object.entries(recorded.states).map(([mask, result]) => [mask, { summary: result.summary, first: result.diagnostics[0] ?? null }]),
);
