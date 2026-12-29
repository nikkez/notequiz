# Note Quiz (`note_quiz`) — Agent Guide

Standalone Blood desktop GUI app for treble-clef note reading practice (`namespace note_quiz`, package `name: "note_quiz"`, `toolchain: "0.0.25"`). User-facing UI text, documentation, and git commit messages are in **English**, using standard English note naming (`B`, with `H` accepted as an input alias).

See [docs/architecture.md](docs/architecture.md) for system design and [README.md](README.md) for user instructions.

## Commands & Verification Gate

Run from `/home/nikke/repos/notequiz`:

```sh
blood check && blood lint && blood test
blood build -o /tmp/note-quiz
BLOOD_NOTE_QUIZ_MUTE=1 /tmp/note-quiz --headless-render /tmp/preview.png --frames 20
rm -f /tmp/note-quiz /tmp/preview.png
```

- Keep `blood lint` at `0 lint findings` and every test green.
- Use `BLOOD_NOTE_QUIZ_MUTE=1` (also disables mic subprocess spawning) or `BLOOD_NOTE_QUIZ_NO_MIC=1` in automated/headless runs.
- Useful live docs: `blood guide`, `blood guide std`, `blood guide ui`, `blood map . --docs`, `blood show --docs <symbol>`.

## Module Ownership

| File | Responsibility |
| --- | --- |
| `package.blood` / `package.lock` | Package manifest (`toolchain: "0.0.25"`, `.Blood` deps, caps, FFI callback grants) |
| `notes.blood` | Diatonic steps (`C4`–`A5`), chromatic pitch classes (`0..12`), English labels (`B`, with `H` alias), landmark hints |
| `levels.blood` | Skill levels 1–5 + `Free`, per-level note pools, mastery goals, sequential unlock logic |
| `stats.blood` | `NoteStats`, reaction-time formatting, EMA speed, adaptive weighting, guided runs, struggle rescue |
| `phrases.blood` | Curated 4-note melodic phrase catalog (79 C-major / A-minor motifs), level filtering, repeat avoidance, `FluentMatcher` |
| `awake.blood` | Cross-platform keep-awake inhibitor (`systemd-inhibit` / `caffeinate` / `SetThreadExecutionState`), X11 reset poke, 2-min idle pause constant |
| `staff.blood` | Vector-drawn 5-line staff, G-clef, ledger lines, landmark guides, run connectors, phrase slurs, ripple/shake effects (`ui.canvas.Ctx`) |
| `sound.blood` | `pkg/audio` `FmVoice` WAV synthesis, `tones_v1/` disk cache, cross-platform `SoundPlayer` (`IoChild`) |
| `mic.blood` | `audio.YinDetector` pitch tracking, RMS gate, 240 ms sustain lock, onset re-arm, echo mute, `MicCapture` (`IoChild`) |
| `storage.blood` | Atomic JSON persistence (`schema_version: 1`) to `$XDG_DATA_HOME/note_quiz/stats.json` |
| `main.blood` | `Msg`/`Flash`/`State`, `draw`, `on_at_cmds` reducer, `AppState`, `ui.app.Runner` event loop |
| `note_quiz_tests.blood` | Unit, pedagogy, canvas overflow, `MemFs` persistence, WAV, pitch-tracker, and headless UI tests |
| `scripts/install-wgpu-native.sh` | One-time Linux installer for `wgpu-native` `v29.0.1.1` into `/usr/local` |

## Architecture & Blood Invariants

- **Language & commits:** Keep all user-facing UI strings, documentation, and git commit messages in English.
- **Pull-yield runner:** `main()` uses `ui.app.Runner` (`while runner.next(...)`) so linear handles (`SoundPlayer`, `MicCapture`) live in `main()` with `defer *.close(move ...)` while `AppState` stays `Discard`. External events (mic polling via `sh.every("mic_poll", ...)`) inject messages via `runner.send(...)`.
- **Linear handles:** `Option<std.sys.IoChild>` updates must use `std.mem.replace` followed by `match move old { .Some(c) => std.sys.IoChild.abort(move c), .None => {} }` — never discard with `let _ =`.
- **Blood syntax & lint:**
  - Explicit `pub` on exported items and `pub struct` fields; `priv` on hidden items/fields.
  - Add `@derive(Copy)` to structs/enums whose fields are all `Copy`; do NOT put `Clone` in `@derive` (non-linear types derive it automatically).
  - Keep `Msg` free of `f32` fields (use `u8`/`u32`) so `@derive(Eq, Show, Copy)` holds.
  - Annotate multi-branch tuple `let` bindings that contain numeric literals (`let (a, b): (T1, T2) = ...`).
  - No trailing semicolons; zero `unsafe`.
- **Persistence boundaries:** Keep `schema_version: 1` compatible with existing `~/.local/share/note_quiz/stats.json`. `mic_mode` is intentionally NOT persisted so the microphone never opens automatically on startup.
- **Canvas guard:** Keep `c.dropped() == 0` in `staff.blood` canvas tests.
- **Linux `wgpu-native` confinement:** Because `ui` is an external `.Blood` dependency, Blood's FFI header check rejects headers under `/home/...` (even via symlinks). Keep real `webgpu.h` / `wgpu.h` and `libwgpu_native.so` in `/usr/local/{include/webgpu,lib}` via `./scripts/install-wgpu-native.sh`.
