# Phase 02.2 — Owner approvals

Recorded 2026-12-30 from the git history, plan summaries and the gate
battery. Nothing here is asserted from memory: where no approval is
recorded, the state is **pending**, never approved.

## Home page text (Plan 02.2-03, ROADMAP "Owner approves")

- Plan 02.2-03 required a human-check: the owner reviews the rendered
  home page block and `site/src/recorded/orders.json` before the push.
- The Plan 02.2-03 summary (`02.2-03-SUMMARY.md`) records the recording
  pipeline and the home page block but does **not** record an owner
  approval. No later summary or gate evidence records one either.
- **State: PENDING / unrecorded.** The home page block is built and
  `record.mjs --check` passes (gate-log), but the owner text approval
  has not been recorded. Do not treat the home page text as approved
  until the owner confirms it.

## First release v0.1.0 — number, notes and tag

- `git tag` lists no tags; `node scripts/upgrade-last-release.mjs`
  exits 0 with "no previous release tag; skipping upgrade gate".
- `CHANGELOG.md` carries the Phase 2.2 entries under `## Unreleased`
  (including `**Breaking:**` entries linked to `docs/upgrade/`).
- The draft-release workflow exists (`.github/workflows/release.yml`,
  Plan 02.2-14) and `node scripts/release-notes.mjs --self-test`
  passes, but **no tag was cut in this phase and the owner has not
  approved the release number, notes or tag**.
- **State: PENDING.** Release number/notes/tag approval remains with
  the owner before any tag is pushed. No release is published by
  this phase.

## Disclosed debt requiring owner decision

- Workspace fixture stale generated files / lowering `needs` on
  `Next.from_advance` continuations (see `02.2-VERIFICATION.md`
  Disclosed Debt) — owner to approve a lowering-refactor or a
  fixture-regeneration fix in a follow-up phase.
