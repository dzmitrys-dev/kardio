# Phase 2 — UI Review

**Audited:** 2026-12-27
**Baseline:** No Phase 02 UI-SPEC exists; abstract 6-pillar standards — not applicable (no user-facing UI surface built in this phase)
**Screenshots:** not captured (no dev server on localhost:3000, 5173 or 8080 — code-only audit)
**Interaction captures:** off (workflow.ui_interaction_capture is false)

---

## Scope Determination: No UI Surface in Phase 02

Phase 02 ("HTTP, Routing, and Channels") delivers the Kardio Blood 0.0.24 HTTP framework, routing/middleware/security/session/CSRF/crypto/telemetry/health/limits/uploads/assets runtime, Hub/SSE/WebSocket channels, CLI `check`/`check --deploy`/introspection rules, and generated server/startup/helpers. It does not build a frontend application UI:

- `src/` contains 98 files, all `.blood`; there are 0 `.tsx`, `.jsx`, `.css`, or `.scss` files (`find src \( -name "*.tsx" -o -name "*.jsx" -o -name "*.css" -o -name "*.scss" \)` → empty).
- No `02-UI-SPEC.md` exists in the phase directory, and `components.json` does not exist (shadcn not initialized; no third-party registry surface). The only UI-SPEC in `.planning/` is the approved Phase 1 `01-UI-SPEC.md`, which covers the Phase 1 CLI/scaffold contract, not a Phase 2 design surface.
- `02-CONTEXT.md:11` explicitly places "fullstack views and SEO" out of scope (Phase 5).
- `src/cli/templates.blood` changed substantially (667 lines in the phase range) but the diff contains only generated Blood server/routes/helpers/prelude/smoke templates: 0 changed lines match `<html`, `<main`, `--color-`, `kardio.css`, or `Fullstack scaffold`. The Phase 1 scaffold HTML/CSS template is unchanged.
- `site/` (Astro documentation/landing site) received docs-in-step content only from Phase 2 plans: `site/src/data/status.ts` works/planned copy (02-02, 02-20), a one-line Blood version bump in `site/src/pages/index.astro` 0.0.23 → 0.0.24 (02-01), docs `*.mdx` text and `site/src/recorded/*.json` (02-20). The single `site/src/styles/landing.css` change in the commit range came from concurrent non-Phase-2 commit `c951448`, not a Phase 2 plan. No page, component, layout, or interaction work belongs to Phase 2.
- CLI-visible changes are the `--deploy` option/help/example copy in `src/cli/args.blood` and diagnostic strings rendered through the existing Phase 1 CLI presenter; they are not a new visual/interaction UI surface for this audit.

Per the audit objective, pillars are marked **N/A** rather than inventing UI findings.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | N/A | No UI/component copy surface built; only CLI diagnostics/help text (Phase 1 CLI contract) and docs copy in `site/` |
| 2. Visuals | N/A | No rendered screens, components, or visual hierarchy in Phase 02 (98/98 `src/` files are `.blood`) |
| 3. Color | N/A | No app-UI color tokens/classes/hardcoded colors changed; scaffold CSS template untouched |
| 4. Typography | N/A | No UI font sizes or weights introduced |
| 5. Spacing | N/A | No UI spacing classes or layout tokens introduced |
| 6. Experience Design | N/A | No interactive frontend states; runtime cancellation/session/drain behavior is HTTP library semantics, not screen interaction |

**Overall: N/A (not applicable — no UI surface; not a numeric 0/24 or a passing 24/24)**

---

## Top 3 Priority Fixes

None — Phase 02 has no user-facing UI surface, so there are no UI findings to fix. Non-UI follow-ups recorded in phase summaries (for example the native `Http.run` fork-capture ownership blocker and the middleware non-empty `needs` restriction in `02-20-SUMMARY.md`) are runtime/compiler matters outside a UI audit.

---

## Detailed Findings

### Pillar 1: Copywriting (N/A)

- No TSX/JSX component copy exists. Greps over `src --include="*.tsx" --include="*.jsx"` for generic labels (`Submit|Click Here|OK|Cancel|Save`), empty-state patterns (`No data|No results|Nothing|Empty`), and error patterns (`went wrong|try again|error occurred`) each returned 0 matches.
- User-visible text added in Phase 02 consists of CLI diagnostics/help copy (for example `--deploy` in `src/cli/args.blood:531-597` and stable `kardio::...` diagnostic codes) and documentation/status copy in `site/`. These are governed by the CLI/documentation contracts (`01-UI-SPEC.md`, `docs/CLI.md`) and are not a Phase 02 UI copy surface; no UI copy defect can be evidenced.

### Pillar 2: Visuals (N/A)

- No screens or components exist to inspect: `src/` is 98 `.blood` files and zero frontend files. Focal-point, visual-hierarchy, and icon-button/aria-label checks have no target. No Phase 02 visual finding is supportable.

### Pillar 3: Color (N/A)

- Accent (`text-primary|bg-primary|border-primary`) and hardcoded-color (`#...|rgb(`) greps over TSX/JSX returned 0 matches; there are no TSX/JSX files.
- `src/cli/templates.blood` diff from phase start to end has 0 changed lines matching HTML/CSS scaffold content (`<html`, `<main`, `--color-`, `kardio.css`, `Fullstack scaffold`); no palette or token change. `site/src/styles/landing.css` changed only in concurrent commit `c951448`.

### Pillar 4: Typography (N/A)

- Font-size and font-weight greps over TSX/JSX returned 0 matches; no UI type scale was added or modified. CLI output uses the terminal's own monospace and only the existing Phase 1 bold/ANSI rules.

### Pillar 5: Spacing (N/A)

- Spacing-class and arbitrary-spacing greps over TSX/JSX returned 0 matches; no layout spacing tokens changed. The scaffold CSS template spacing was not touched.

### Pillar 6: Experience Design (N/A)

- Loading/error/empty/disabled state greps over TSX/JSX returned 0 matches; no interactive frontend exists in this phase.
- Phase 02 implements HTTP request scopes, disconnect cancellation, timeout/overload responses, sessions/CSRF, SSE/WebSocket channels and drain semantics. These are library/runtime behaviors verified through `Http.Memory` and deterministic broker/scope tests, not screen interaction; scoring them under the UI Experience Design pillar would invent UI findings.

---

## Files Audited

Required reading:
- `.planning/phases/02-http-routing-and-channels/02-CONTEXT.md`
- `.planning/phases/02-http-routing-and-channels/02-01-PLAN.md` through `02-20-PLAN.md` (20 plans)
- `.planning/phases/02-http-routing-and-channels/02-01-SUMMARY.md` through `02-20-SUMMARY.md` (20 summaries)

Context and evidence:
- `AGENTS.md`
- `.planning/phases/01-cli-and-agent-contract/01-UI-SPEC.md` (applicability check only)
- `.planning/phases/02-http-routing-and-channels/02-UI-SPEC.md` — absent
- `components.json` — absent (registry audit skipped)
- `src/` file scan (98 `.blood`, no `.tsx/.jsx/.css/.scss`)
- `src/cli/templates.blood` (Phase 02 diff)
- `src/cli/args.blood` (Phase 02 diff)
- `site/src/pages/index.astro` (Phase 02 diff)
- `site/src/data/status.ts` (Phase 02 diffs)
- `site/src/styles/landing.css` (range diff attributed to concurrent `c951448`)
- `site/src/content/docs/docs/*.mdx` (Phase 02 docs copy changes per 02-20 plan/summary)
- `.planning/ui-reviews/.gitignore` (gitignore gate)
