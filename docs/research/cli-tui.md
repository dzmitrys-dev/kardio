# Terminal UI in the Kardio CLI

Research note, 2026-12-27, Blood 0.0.24 on Linux x64. **[I]** marks inference. Code marked *compiled* was built and tested as a prototype. Code marked *sketch* was not.

## Short answer

- Use `pkg/tui` in three places: printed blocks, questions, and a full-screen `kardio dev`.
- Use `pkg/terminal` directly only for capabilities, cleaning untrusted text, and writing colours.
- Pipes, CI, `--json` and `--plain` never get escape codes or questions.
- `kardio dev` prints a line log by default. The full screen is opt-in.
- Put the CLI in its own package first. Otherwise every app that depends on `kardio` must approve native access for a terminal library it never uses.
- Insert a small Phase 2.1 for output and questions. The dashboard belongs to Phase 3.1.

## 1. What the packages do

| | [`pkg/tui`](https://github.com/anomalyco/blood/tree/v0.0.24/pkg/tui) | [`pkg/terminal`](https://github.com/anomalyco/blood/tree/v0.0.24/pkg/terminal) |
|---|---|---|
| Role | Layout, focus, widgets, event loop | Cell grid, encoder, key decoder, terminal host |
| Use for | Full screen, inline questions, tables | Colour depth, `sanitize`, `write_sgr` |
| Has | Text input, buttons, table, tabs, dialog, progress bar, spinner glyphs, virtual list | Resize, mouse, Unicode width, crash cleanup |
| Lacks | Ready select list, form, one-shot printing | Widgets |

`tui.RunConfig { alt_screen: false, inline_rows: 5 }` draws under the prompt instead of taking the whole screen.

| Question | Finding |
|---|---|
| Tests | 241 (`tui`) and 447 (`terminal`) upstream tests pass here |
| Maturity | Young: the public history of `pkg/tui` starts on 2026-12-22. Expect API changes **[I]** |
| Grants | `allow_ffi: true` and `.Env` for both. No C sources |
| Own package | Needs `ffi: Ffi {}`, because `tui.run` needs `std.os.Libc` ([open issue](https://github.com/anomalyco/blood/issues/2927)) |
| Size | `kardio` release: 2.51 MB; with printing 2.91 MB; with everything 3.15 MB |
| Start | `kardio --help`: 0.53 ms before, 0.56 ms after |
| Printing | About 0.1 ms per diagnostic |
| Platforms | Ran on Linux. macOS arm64 and Windows x64 compile to IR only. Windows input was [fixed on 2026-12-23](https://github.com/anomalyco/blood/pull/392) |
| `NO_COLOR` | Non-empty means no colour, as [no-color.org](https://no-color.org) says |
| Not a terminal | `tui.run` returns without drawing, so the CLI must check first |
| Piped stdin | `tui.run` always uses descriptors 0 and 1 ([open issue](https://github.com/anomalyco/blood/issues/2929)) |
| Screen readers | No support found in either package |

**Terminal restore.** I ran the dashboard in a pseudo terminal and sent signals. After INT, TERM, HUP, QUIT, SEGV and ABRT, the screen and terminal mode were restored. After KILL they were not; the user must run `reset`. Resizing to 40x10, 8x3 and 120x40 did not crash it.

**Package cost.** I made a library that depends on `tui`, and an app that calls one unrelated function in it. `blood pkg lock` refused the app until it approved `allow_ffi` for the library, `tui` and `terminal`. A separate CLI package avoids this **[I]**.

## 2. What Kardio does today

`src/cli/output.blood` already handles TTY, `NO_COLOR`, `TERM=dumb` and `--json`. Gaps:

- Width comes from `COLUMNS`, which shells often do not export. In a 50-column terminal, `kardio --help` printed 83-column lines. `std.os.term_winsize` gives the real width.
- An empty `NO_COLOR` also disables colour.
- Escape helpers exist in four files.
- No code in `src/cli` cleans control characters. A file name or message could send escape codes to the terminal **[I]**.

## 3. Prototypes

### One decision for every command (compiled)

```blood
pub enum Mode { Json, Plain, Styled, Interactive }

pub fn mode_of(f: Facts) -> Mode {
    if f.json { return .Json }
    if f.plain || !f.stdout_tty || f.dumb { return .Plain }
    if f.stdin_tty && !f.no_input && !f.ci { return .Interactive }
    if f.color { .Styled } else { .Plain }
}
```

`Facts` is a plain struct, so tests need no environment. `std.sys.ColorMode.Auto.is_enabled(1)` supplies `color`.

### Printed `kardio check` (compiled)

`tui` has no one-shot print. The prototype renders a block in memory, then copies the grid to ordinary lines in about 35 lines of code. There is no cursor movement, so scrollback and copying work.

```blood
let rt = tuicli.ui.printer<u8>(cols, 64u16, color, env)
for d in ds {
    rt.render(0u64) { mut v => draw_diag(d, mut v) }
    tuicli.ui.push_lines(rt, color, mut out)
}
```

```text
error [kardio::needs::undeclared]
handler touches kardio.Queue but does not declare it in needs
  --> app/actions/create_user.blood:3:13
3 |     needs { kardio.Db }
                ^^^^^^^^^
hint: add kardio.Queue to the needs row, then run kardio check again
```

Lessons:

- Set colour depth to `C16`. The default theme paints its own background over the whole width.
- The grid cuts long lines, but Kardio promises never to truncate. Wrap prose. Print patches and source lines outside the grid, so they can be copied.
- One grid holds at most 512 rows. Render one diagnostic at a time.

### Questions in `kardio new` (compiled)

```blood
let config = tui.RunConfig { alt_screen: false, inline_rows: 5u16, mouse: false }
tui.run(mut rt, mut s, config, wake, inbox,
    { mut s, mut v => draw(mut s, mut v) },
    { _, move _m => tui.Action.None },
    { mut s, ev, _ => on_event(mut s, ev) })
```

- Only a bare `kardio new` asks. `kardio new shop` behaves as today.
- After the last answer it prints the equal command: `kardio new shop --mode api --db sqlite`.
- With piped stdin, `CI=true` or `--no-input`, it exits 2 at once and names the flags.

### `kardio dev` screen (compiled, with sample events)

```text
check      failed   1 error; the last good app keeps running
server     running  http://127.0.0.1:3000
database   ok       sqlite var/dev.db
worker     running  2 queues
──────────────────────────────────────────────
server     GET /products/38 200 1 ms
worker     GET /products/39 200 1 ms
q quit  r restart  Tab filter: all  Up/Down scroll (following)
```

The screen and the line log read the same events. On exit, the last log lines are printed to the normal screen. `--tui` without a terminal exits 2.

## 4. Testing

`tui.TestApp` draws into memory, so `blood test` needs no terminal (compiled):

```blood
let app = tui.TestApp.new<u8>(80u16, 16u16)
let _ = app.draw { mut v => draw(mut s, mut v) }
assert app.contains("server     running  http://127.0.0.1:3000")
assert tui.audit_frame(app.rt.view.decl, app.rt.laid, app.rt.grid).len() == 0
```

- Keep state changes in plain functions, and send keys as `terminal.Event.Key`.
- Fix the size and pass the clock. Compare text, not escape bytes.
- `tui.golden_diff` compares snapshots.
- Assert that styled output without escapes equals plain output.
- Keep one pseudo-terminal test in CI for signals and restore.

These tests found a real bug: a new `tui.VList` does not follow new lines until told to.

## 5. What others do

| Tool | Default | Lesson |
|---|---|---|
| [Turborepo](https://turborepo.dev/docs/reference/configuration) | `"stream"`; the TUI is opt-in | Its TUI drew a [much-discussed report](https://github.com/vercel/turborepo/issues/8372) about copying and slow scrolling |
| [Tilt](https://blog.tilt.dev/2020/06/19/the-right-display-for-now.html) | Since 0.15: short status and keys | It used to open a terminal GUI first; users then missed better views |
| [process-compose](https://f1bonacc1.github.io/process-compose/tui/) | Full screen | Needs a flag or variable to turn off |
| [Overmind](https://github.com/DarthSim/overmind) | Merged log | Uses tmux to reach a single process |
| [Rails `bin/dev`](https://github.com/rails/rails/pull/52433) | Plain server | One command name for every app |
| [Vite](https://github.com/vitejs/vite/blob/main/packages/vite/src/node/shortcuts.ts) | Log, plus key and Enter | Shortcuts only with a TTY stdin and no `CI` |
| [Aspire](https://aspire.dev/reference/cli/commands/aspire-run/) | Short status, log file path | [`--non-interactive`](https://aspire.dev/reference/cli/includes/option-non-interactive/) stops prompts and spinners |
| [Phoenix](https://hexdocs.pm/phoenix/Mix.Tasks.Phx.New.html) | One question | `--install` and `--no-install` answer it |
| [Laravel](https://laravel.com/docs/12.x/artisan) | Can ask for missing arguments | Ask only for what is missing |
| [huh](https://github.com/charmbracelet/huh#accessibility) | Form | Accessible mode uses plain prompts |

[clig.dev](https://clig.dev/) says: prompt only when stdin is a terminal, never require a prompt, and show no animation when stdout is not a terminal. GitHub found that [braille spinners](https://github.blog/engineering/user-experience/building-a-more-accessible-github-cli/) are a problem for screen readers. In Bubble Tea, [logging above a full screen](https://github.com/charmbracelet/bubbletea/issues/1804) is still an open request.

## 6. Decision table

All commands have plain output. "Styled" means printed blocks, never a screen.

| Command | On a terminal | Question | Full screen | `--json` |
|---|---|---|---|---|
| `new` | Styled | Only without a name | No | Yes |
| `gen` | Styled diff | No | No | Yes |
| `check` | Styled excerpt and hint | No | No | Yes |
| `map` | Styled tree | No | No | Yes |
| `routes` | Table | No | No | Yes |
| `sync` | One line | No | No | Yes |
| `test` | Styled failures, status line | No | No | Yes |
| `doctor` | Checklist | No | No | Yes |
| `db status` | Table | No | No | Yes |
| `db migrate` | Line per migration | Only before data loss; `--yes` answers | No | Yes |
| `dev` | Line log | No | `--tui` | `plan`, `status`, `logs` |
| `build` | Status line, summary | No | No | Yes |
| `console` | Line editor | It is interactive | No | Through `eval` |
| `jobs` | Table | Before purge; `--yes` answers | `jobs --tui`, later | Yes |

**Rules for agents and scripts**

1. `--json` wins over everything: one object, no questions, no escape codes.
2. A question appears only for a missing required value, and only when stdin and stdout are terminals.
3. `--no-input`, a set `CI`, or `TERM=dumb` turns questions off. The error names the flags and exits 2.
4. `--plain` turns off colour, status lines and questions.
5. `FORCE_COLOR` may add colour to a pipe. It never enables questions.
6. Status lines go to stderr, only on a terminal, and use words rather than braille.
7. Destructive commands without a terminal need `--yes`.

Some agents run commands inside a pseudo terminal **[I]**. Rule 2 still protects them when they pass the required values.

**`kardio dev` default [I].** Start with the line log. `--tui` opens the screen. A later step can add `t` + Enter to switch, as Vite does with its keys. Child output must go through pipes, or it will damage the screen.

## 7. Phase plan

### Phase 2.1: CLI output and questions (inserted, small)

It should follow Phase 2, because Phase 2 is changing the same `src/cli` files. It should come before `kardio dev`, which reuses the output code.

- **CLI-12**: The CLI is a separate package. The `kardio` library does not depend on `tui` or `terminal`.
- **CLI-13**: One function picks the output mode. `--plain` and `--no-input` work on every command.
- **CLI-14**: Human output uses shared printed blocks with the real terminal width and cleaned text. `check` shows a source excerpt.
- **CLI-15**: A bare `kardio new` asks for name, mode and database on a terminal. Every question has an equal flag.

**Success criteria**

1. With piped output, no command writes an escape byte, for every command and for success and failure.
2. Without a terminal on stdin, no command waits for input. Each case ends within a test timeout.
3. Styled output with escapes removed equals plain output.
4. `--json` output is unchanged; the existing contract tests pass.
5. A file name with escape codes prints as harmless text.
6. At 40 columns, no message or hint is truncated, and a printed patch still applies.
7. Cancelling a question writes no file and restores the terminal.
8. An app that depends on `kardio` needs no grant for `tui` or `terminal`.
9. `kardio --help` starts at most 1 ms slower, and the binary grows by less than 1 MB.

### Phase 3.1: Local development

- **CLI-16**: `kardio dev --tui` shows check, server, database, worker and log. The line log and the screen use the same events.

**Success criteria**

1. Without `--tui`, `kardio dev` never enters the alternate screen.
2. `--tui` without a terminal exits 2 and suggests the line log.
3. After quit, Ctrl-C and SIGTERM, the terminal is restored, no child process remains, and the last log lines are visible.
4. The full log is available through `kardio dev logs`.
5. Snapshot tests cover 80x24, 40x10 and no colour.

### Later

- **Phase 7:** worker and scheduler rows, `doctor`, `build`, `console`, and tables for `jobs`. Decide on `jobs --tui` only after people use the tables.
- **Phase 10:** nothing. The admin panel is a web page.

## 8. Risks

- `pkg/tui` is new. Keep all calls in one folder and pin the version.
- A screen can hide logs. Therefore it is opt-in, and logs are also stored.
- Accent colours can look like errors. Always show a status word.
- An inline question leaves its last frame on the screen. Print a clear result below it.
- Raw mode turns Ctrl-C into a key. Use `tui.run` only for questions and the screen, never for a spinner.

## 9. Not verified

- Running on macOS, Windows, tmux or SSH.
- A real screen reader.
- The package split inside this repository, including its effect on `blood build` and CI.
- The dashboard with real child processes and high log volume.
- Wide characters under the `^` marker; the prototype counts bytes.
- Current behaviour of mprocs.

## Open questions

1. Is the line log the right default for `kardio dev`, or should the screen open by default?
2. Which exit code means "cancelled"? The prototype uses 130, but the contract allows only 0 to 3.
3. Should the CLI package live in this repository as a workspace member?
