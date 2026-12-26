import recorded from '../recorded/map.json';

const ROW = 54;
export const W = 1200;
const LEFT = 330;
const RIGHT = 800;

interface Edge { from: string; to: string; kind: string }
const edges = recorded.graph.edges as Edge[];
const label = new Map(recorded.graph.nodes.map((n) => [n.id, n.label]));
const verb: Record<string, string> = { input: 'takes', needs: 'uses', fails: 'can fail with', output: 'returns', uses_table: 'is stored in' };
const rank = ['input', 'needs', 'fails', 'output', 'uses_table'];

const sources = [...new Set(edges.map((e) => e.from))];
const targetsOf = (id: string) => edges.filter((e) => e.from === id).sort((a, b) => rank.indexOf(a.kind) - rank.indexOf(b.kind));
// Small routes first, then the busy one, then models: keeps the lines from crossing.
const order = [
  ...sources.filter((s) => s.startsWith('route:') && targetsOf(s).length === 1 && edges.filter((e) => e.to === targetsOf(s)[0]!.to).length === 1),
  ...sources.filter((s) => s.startsWith('route:') && targetsOf(s).length > 1),
  ...sources.filter((s) => s.startsWith('route:') && targetsOf(s).length === 1 && edges.filter((e) => e.to === targetsOf(s)[0]!.to).length > 1),
  ...sources.filter((s) => s.startsWith('model:')),
];

const rows: string[] = [];
for (const id of order) for (const e of targetsOf(id)) if (!rows.includes(e.to)) rows.push(e.to);

const y = (row: number) => row * ROW + ROW / 2;
export const H = rows.length * ROW;

export const targets = rows.map((id, i) => {
  const kind = edges.find((e) => e.to === id)!.kind;
  return { id, label: label.get(id)!, kind, verb: verb[kind]!, top: (y(i) / H) * 100 };
});

export const nodes = order.map((id) => {
  const out = targetsOf(id);
  const at = out.map((e) => rows.indexOf(e.to));
  const cy = y(at.reduce((a, b) => a + b, 0) / at.length);
  return {
    id,
    label: label.get(id)!,
    isRoute: id.startsWith('route:'),
    top: (cy / H) * 100,
    lines: out.map((e, i) => {
      const ty = y(at[i]!);
      const turn = RIGHT - 60;
      return { to: e.to, kind: e.kind, d: `M${LEFT} ${cy}H${turn - Math.abs(ty - cy)}L${turn} ${ty}H${RIGHT}` };
    }).sort((a, b) => Number(b.kind === 'fails') - Number(a.kind === 'fails')), // red under black where they share a track
    facts: rank.map((kind) => ({ kind, verb: verb[kind]!, names: out.filter((e) => e.kind === kind).map((e) => label.get(e.to)!) })).filter((f) => f.names.length),
  };
});
export const busiest = nodes.reduce((a, b) => (b.lines.length > a.lines.length ? b : a)).id;
export { LEFT, RIGHT };
