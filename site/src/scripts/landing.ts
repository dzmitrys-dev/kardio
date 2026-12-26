interface Diagnostic {
  code: string; message: string; file: string; line: number;
  contract: { missing: string[] };
  patch: { diff: string };
}
interface State { first: Diagnostic | null; summary: { files: number; checked_contracts: number } }

const $ = <T extends Element>(selector: string, root: ParentNode = document) => root.querySelector<T>(selector)!;
const $$ = <T extends Element>(selector: string, root: ParentNode = document) => [...root.querySelectorAll<T>(selector)];

function el(tag: string, className: string, ...children: (Node | string)[]) {
  const node = document.createElement(tag);
  node.className = className;
  node.append(...children);
  return node;
}

// The contract: every state was recorded from the real `kardio check --json`.
const states: Record<string, State> = JSON.parse($('#states').textContent!);
const contract = $<HTMLElement>('.contract');
const names = $$<HTMLButtonElement>('[data-bit]', contract);
const out = $<HTMLElement>('.out', contract);
const view = $<HTMLButtonElement>('#view');
const whole = Number(contract.dataset.whole);
let mask = whole;
let asJson = false;

function drawContract() {
  const { first, summary } = states[mask]!;
  for (const button of names) button.setAttribute('aria-pressed', String(Boolean(mask & (1 << Number(button.dataset.bit)))));
  for (const arm of ['needs', 'fails']) {
    const gone = names.filter((b) => (b.closest('.fails') ? 'fails' : 'needs') === arm && b.getAttribute('aria-pressed') === 'false');
    contract.style.setProperty(`--${arm}-gone`, String(gone.length));
  }
  contract.classList.toggle('broken', first !== null);
  contract.classList.toggle('json', asJson);
  view.textContent = asJson ? 'Show text' : 'Show JSON';

  if (asJson) {
    const json = el('pre', '', JSON.stringify({ ok: first === null, diagnostics: first ? [first] : [] }, null, 2));
    json.tabIndex = 0;
    out.replaceChildren(json);
    return;
  }
  if (!first) {
    out.replaceChildren(
      el('p', 'say', el('strong', '', 'No diagnostics.'), ' The app satisfies the checked Kardio contracts.'),
      el('p', 'where', `${summary.files} files, ${summary.checked_contracts} contracts checked`),
    );
    return;
  }
  const changed = first.patch.diff.split('\n').filter((l) => /^[+-](?!\+\+|--)/.test(l));
  const apply = el('button', 'apply', 'Apply the patch') as HTMLButtonElement;
  apply.type = 'button';
  apply.addEventListener('click', () => {
    for (const button of names) if (first.contract.missing.includes(button.textContent!)) mask |= 1 << Number(button.dataset.bit);
    drawContract();
    // The button is gone if the contract is whole again: keep keyboard focus nearby.
    ($<HTMLButtonElement>('.apply', out) ?? names[0]!).focus({ preventScroll: true });
  });
  out.replaceChildren(
    el('p', 'say', el('strong', '', first.code), ` ${first.message}`),
    el('p', 'where', `${first.file}:${first.line}`),
    el('pre', 'patch', ...changed.map((l) => el('span', l[0] === '+' ? 'add' : 'del', `${l}\n`))),
    apply,
  );
}

for (const button of names) {
  button.disabled = false;
  button.addEventListener('click', () => {
    mask ^= 1 << Number(button.dataset.bit);
    drawContract();
  });
}
view.hidden = false;
view.addEventListener('click', () => {
  asJson = !asJson;
  drawContract();
});

// The map.
const board = $<HTMLElement>('.board');
function pick(id: string) {
  for (const b of $$<HTMLButtonElement>('.from', board)) b.setAttribute('aria-pressed', String(b.dataset.id === id));
  const lines = $$<SVGPathElement>('.track', board);
  for (const l of lines) l.toggleAttribute('data-on', l.dataset.from === id);
  for (const l of lines.filter((x) => x.dataset.from === id)) l.parentElement!.insertBefore(l, $('.stop', board)); // on top
  for (const d of $$<HTMLElement>('[data-facts]', board)) d.hidden = d.dataset.facts !== id;
}
for (const b of $$<HTMLButtonElement>('.from', board)) b.addEventListener('click', () => pick(b.dataset.id!));

// Theme: the same key as the docs use.
const theme = $<HTMLButtonElement>('#theme');
const root = document.documentElement;
const nameTheme = () => (theme.textContent = root.dataset.theme === 'dark' ? 'Light' : 'Dark');
theme.hidden = false;
nameTheme();
theme.addEventListener('click', () => {
  root.dataset.theme = root.dataset.theme === 'dark' ? 'light' : 'dark';
  try { localStorage.setItem('starlight-theme', root.dataset.theme); } catch { /* private mode: not remembered */ }
  nameTheme();
});

const copy = $<HTMLButtonElement>('#copy');
if (navigator.clipboard) {
  copy.hidden = false;
  copy.addEventListener('click', async () => {
    const done = await navigator.clipboard.writeText($('#install').textContent!).then(() => true, () => false);
    copy.textContent = done ? 'Copied' : 'Copy failed: select the text';
    setTimeout(() => (copy.textContent = 'Copy commands'), 2000);
  });
}
