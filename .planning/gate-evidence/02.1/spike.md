# Phase 02.1 — D-01/D-02 split spike verdicts (Blood 0.0.25, no files moved)

Throwaway sibling skeleton under `cli/` plus a temporary root
`workspace.blood`; both deleted before commit. No `src/cli` file was
moved by this plan. Toolchain: `blood 0.0.25 (store vintage #e480e909)`.
Pinned Blood commit for all `.Blood` deps: `427981f4d5a53da52eaa1f70b75170bd23c2de46`.

## Fixed layout (spike-proved, for Plan 05)

```text
workspace.blood          # Workspace { members: [".", "cli"] } at repo root
package.blood            # library "kardio" (unchanged by spike; no tui/terminal)
package.lock             # ONE workspace lock at root (not per-package)
cli/package.blood        # Package "kardio_cli", entry below
cli/bin/kardio.blood     # namespace kardio_cli.cli, pub fn main()
cli/src/cli/*.blood      # mirrors today's src/cli/*.blood tree
```

- Entry namespace (exact): `kardio_cli.cli.main`
  (`entry: "kardio_cli.cli.main"`, file declares `namespace kardio_cli.cli`).
- Library-by-path dep requires the workspace: without `workspace.blood`,
  `blood pkg lock` in `cli/` failed with
  `dependency 'kardio' at '..' does not resolve to a workspace member; declare both packages in a workspace at their common ancestor`.
- The `kardio` Dep must carry the library's passthrough caps or build fails:
  `Dep { name: "kardio", source: .Path { path: ".." }, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }`
  (error without: `dependency 'kardio' requires capabilities .Clock, .Fs, .Net, .Process, .Random, .Scheduler, not granted`).

## (a) Sibling `blood build` — PROVED

Skeleton `cli/package.blood` (below) + `cli/bin/kardio.blood` calling
`kardio.cli.non_tty_width()` from the library by path:

```text
$ (cd cli && blood build kardio_cli.cli.main -o /tmp/opencode/kardio-cli-spike)
ok: built kardio_cli.cli.main -> /tmp/opencode/kardio-cli-spike
$ /tmp/opencode/kardio-cli-spike
spike width=80
$ blood build kardio_cli.cli.main -o /tmp/opencode/kardio-cli-spike2   # from repo root
ok: built kardio_cli.cli.main -> /tmp/opencode/kardio-cli-spike2
```

## (b) `blood pkg lock` transitives — PROVED (generated, no hand-written hashes)

`blood pkg lock` (in `cli/`, workspace at root) printed
`pkg: 14 verified dependencies` and generated the single root
`package.lock` entries for `tui` (deps `["fuzzy", "terminal", "ui.doc", "ui.tokens"]`),
`terminal` (deps `["ansi", "ui.tokens"]`), `ansi`, `fuzzy`, `ui.doc`,
`ui.tokens`, all at commit `427981f4…`. First attempt without caps was
refused (`direct dependency 'tui' … requires caps: [.Env]`,
same for `terminal`); adding `caps: [.Env], allow_ffi: true` to both
Deps made lock succeed. Note: `blood pkg lock` reported exit through a
pipe in this shell; the lock file contents above are the proof.

## (c) FFI grant placement — PROVED

The CLI manifest carries everything; the library manifest stays clean
(`grep tui package.blood` → no matches):

```blood
Package {
    name: "kardio_cli"
    version: "0.1.0"
    entry: "kardio_cli.cli.main"
    ffi: Ffi {}
    deps: [
        Dep { name: "kardio", source: .Path { path: ".." }, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] },
        Dep { name: "tui", source: .Blood, caps: [.Env], allow_ffi: true },
        Dep { name: "terminal", source: .Blood, allow_ffi: true },
    ]
}
```

Evidence: calling `std.os.term_winsize` (needs `std.os.Libc`) from the
CLI `main` failed check with
`cannot provide std.os.Libc: package does not declare capability .Ffi`
until `ffi: Ffi {}` was added to `cli/package.blood` (the same shape
`pkg/tui` itself declares: `ffi: Ffi {}`, "No C symbols of its own").
Direct-dep `allow_ffi: true` + `caps: [.Env]` on `tui`/`terminal` was
sufficient; no `grants:` section was needed for the spike entry/probe.
An app depending only on the library needs none of this (criterion 7
shape preserved).

## (d) Exact 0.0.25 spellings — PROVED with one correction

Compile/run probe (`cli/src/cli/spike_probe.blood`, deleted with the
skeleton) called from the spike `main`; final run:

```text
$ (cd cli && blood build kardio_cli.cli.main -o /tmp/opencode/kardio-cli-spike && /tmp/opencode/kardio-cli-spike)
ok: built kardio_cli.cli.main -> /tmp/opencode/kardio-cli-spike
spike width=80
config_rows=5 drawn=90 rendered=6 clean=ab color=false cols=0
```

Proved spellings (all at 0.0.25):

| Spelling | Verdict |
|---|---|
| `tui.RunConfig { alt_screen: false, inline_rows: 5u16, mouse: false }` | Compiles/runs (`config_rows=5`) |
| `tui.TestApp.new<u8>(80u16, 16u16)`, `TestApp.draw { mut _v => () }` | Compiles/runs (`drawn=90`) |
| `tui.Runtime.new<u8>(cols, rows, ui.tokens.Theme.Dark, terminal.caps_for_env(...), config)`, `Runtime.render(0u64) { mut _v => () }` | Compiles/runs (`rendered=6`) |
| `terminal.sanitize("a<ESC>[31mb")` | Returns `"ab"` (`clean=ab`) |
| `std.sys.ColorMode.Auto.is_enabled(1i32)` | Compiles; `false` on a pipe (`color=false`); needs `{ std.sys.Env, std.sys.Stdio, std.os.Libc }` |
| `std.os.term_winsize(1i32)` → `std.sys.Winsize { rows, cols, x_pixels, y_pixels }` | Compiles; pipe yields `cols=0` via `try { …? } catch { std.os.Errno { .. } => … }` (plain `try { f() }` without `?` is refused) |
| `tui.printer` / `push_lines` | **REFUTED as pkg spellings**: no `printer` exists in `pkg/tui` at 0.0.25 (`blood map --sig 'tui.*'`); the research prototype's printer was its own helper over `Runtime.render`. Wave 5 builds its printed-block helper over `Runtime.new`/`render` + line capture, not a pkg printer. |

`ui.tokens.Theme.Dark` was reachable from the CLI package through the
`tui` dep chain in the probe. `terminal.ColorDepth.C16` exists
(`pub enum ColorDepth { Mono, C16, C256, Truecolor }`) for D-08 depth.

## (e) Cli build/test commands + corpus home — PROVED / CONFIRMED

Build (either cwd, workspace at root):

```text
blood build kardio_cli.cli.main -o ./kardio-bin
```

Tests: a named target works from repo root and from `cli/`:

```text
$ blood test 'kardio_cli.cli.spike sanitize and run config spellings'
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

Warning proved by the spike: bare `blood test` inside `cli/` is
workspace-wide (picked 593 tests across both members; 579 passed,
14 library fixture tests failed `std.sys.IoError` on root-relative
paths when cwd=`cli/`). Plan 05/CI must run target-named cli tests or
run from the root, not bare `blood test` in `cli/`.

Corpus home verdict: **CONFIRM the Task 1 provisional home**
`tests/corpus/breaks_corpus_tests.blood` in the main `kardio` package
(`test_deps: [Dep { name: "verify", source: .Blood }]`). Proof:
`blood test --list` at root lists
`kardio.corpus.corpus pilot guard negation mutant is caught (depth 0, Direct) native`,
and the targeted lane passes — so the corpus runs in the default
hermetic `blood test`/CI lane without relocating. No fixture-package
fallback was needed, and the standing corpus stays in the library
package (the split moves CLI code only).

## Budget note for Plan 05 CI wiring

`scripts/check-cli-budget.sh` measures the median of 20 `--help` runs
as child CPU time (user+sys, `getrusage`), thresholds unchanged
(+1 ms / +1 MB). This method was adopted during this plan after the
wall-clock median proved unusable on a shared host: with an unchanged
binary it swung between ~0.5 ms and ~4 ms within minutes under load
(load average 19–51; one run breached the +1 ms budget at 2.897 ms
wall vs a 0.680 ms wall baseline). CPU-time medians stayed in a
~0.3 ms band across repeated runs under the same load
(1.25–1.56 ms at load ~51 in the final check). The baseline fixture
records `"clock": "child_cpu_user_sys"` so the method is explicit;
Plan 05 wires the script into CI as planned.

## Spike disposition

Mechanics PROVED (layout/entry/lock/FFI/spellings/commands above);
the only refuted item is the assumed `tui.printer` pkg spelling.
Skeleton (`cli/`, root `workspace.blood`, spike lock changes) deleted
before commit; `git status` at commit shows no moved `src/cli` file.
