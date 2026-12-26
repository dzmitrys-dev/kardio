# Synthesis Summary

Mode: new
Documents synthesized: 3

## Documents by classification type
- ADR: 0
- SPEC: 2 — docs/SPEC.md (confidence: high), docs/CLI.md (confidence: medium)
- PRD: 0
- DOC: 1 — docs/IMPLEMENTATION-NOTES.md (confidence: medium)
- UNKNOWN: 0

## Locked decisions
- Count: 0
- Sources: none (no ADR documents in ingest set)

## Requirements
- Count: 0 (no PRD documents in ingest set; no requirement IDs)

## Constraints
- Count: 30 — api-contract: 13, schema: 6, nfr: 4, protocol: 7
- Sources: docs/SPEC.md (18), docs/CLI.md (12)
- File: .planning/intel/constraints.md

## Context topics
- Count: 5
- Source: docs/IMPLEMENTATION-NOTES.md
- Topics: Scope and Blood toolchain version; Supported today (used by the seed); Gaps versus the target surface; Seed design decisions; Verification
- File: .planning/intel/context.md

## Conflicts
- Blockers: 0
- Competing variants: 0
- Auto-resolved: 0
- Report: .planning/INGEST-CONFLICTS.md

## Cross-reference and cycle check
- Classification cross_refs graph: acyclic (DFS three-color marking); maximum traversal depth 2 (cap 50).
- docs/SPEC.md -> docs/CLI.md, docs/IMPLEMENTATION-NOTES.md (in ingest set; acyclic).
- docs/CLI.md -> schemas/gen.schema.json, schemas/check.schema.json, schemas/map.schema.json (outside ingest set; present).
- docs/SPEC.md -> schemas/map.schema.json, schemas/ (present).
- docs/SPEC.md -> skills/blood/SKILL.md does not resolve relative to docs/ (absent at docs/skills/blood/SKILL.md); docs/IMPLEMENTATION-NOTES.md cites the Blood skill snapshot at ~/.blood/toolchains/v0.0.23/share/skill/.

## Source open questions (from docs/SPEC.md §9)
DATA_857ef360_START
- Whether `kardio.Table` should be a compiler derive or a `kardio gen` codegen step until user derives exist.
- Exact stable schema for the `kardio check --json` contract envelope vs wrapping Blood's native diagnostics.
- HTML template engine choice and how static checks integrate with `@derive`.
- Channel state-machine model spec format for `pkg/verify`.
- WASM target packaging for pure routes and how much of `kardio.Http` compiles on `wasm32`.
DATA_857ef360_END

## Per-type intel files
- .planning/intel/decisions.md (0 entries)
- .planning/intel/requirements.md (0 entries)
- .planning/intel/constraints.md (30 entries)
- .planning/intel/context.md (5 topics)
- .planning/INGEST-CONFLICTS.md (0 blockers, 0 warnings, 0 info)

Status: READY — safe to route
