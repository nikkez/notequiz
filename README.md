# Note Quiz

Interactive treble-clef sight-reading trainer written in [Blood](https://github.com/anomalyco/blood).

## Getting Started, Build & Tests

On Linux, install `wgpu-native` (`v29.0.1.1`) once into `/usr/local`:

```sh
./scripts/install-wgpu-native.sh
```

Then run the standard commands directly:

```sh
blood run
blood build -o ./note_quiz
blood check
blood lint
blood test
```

## Keys & Controls

- **`C`–`B` / `H`** — answer directly by note letter (or click the note buttons)
- **`P`** — toggle piano keyboard mode (`A S D F G H J` = white keys, `W E T Y U` = black keys)
- **`I`** — toggle microphone mode / guitar pitch detection (`pw-record` / `parec` / `arecord` / `ffmpeg`, any octave)
- **`L`** — toggle phrase mode (4-note melodic phrases only)
- **`V`** — toggle fluent play-through mode (checks smooth play-through after a hesitant first read)
- **`R`** — start an ascending or descending guided run targeting your hardest note
- **`K`** — show / hide landmark guides
- **`M`** — toggle sound on / off
- **`1`–`5`, `0`** — switch skill level (`0` = Free Practice)
- **`Space`** — skip the current note or advance immediately

## Features

- Vector-drawn treble-clef staff (`C4`–`A5`) with ledger lines, landmark guides, and animated feedback. Wrong guesses appear as a gray dashed ghost note (with `#` when sharp) aligned with the active note.
- 5 sequentially unlocked skill levels (`Landmarks` → `Fluency`) plus Free Practice, reaction-time tracking, and adaptive practice with guided runs.
- Melodic 4-note phrases (C major / A minor): appear both adaptively during regular practice and exclusively in `Phrases (L)` mode; completed phrases are drawn with a slur and replayed as a smooth melody.
- Smart fluent play-through (`Fluent (V)`): if the initial reading pass has mistakes or hesitation, the app replays the melody and waits for a smooth play-through (`≤ 1.5 s` / note, `≤ 4.5 s` total). Free exploration and restarts never penalize stats; clean, fluent first tries pass immediately.
- Display keep-awake and automatic pause: inhibits screen blanking/sleep while practicing (`systemd-inhibit` + `xset s reset` / `xdg-screensaver` on Linux). After 2 minutes without input or detected notes, practice pauses (`Paused`) and releases the inhibitor so the display may sleep; any played note or key/click resumes automatically.
- Optional piano keyboard mode (`P`), synthesized WAV feedback tones (`M`), and guitar-friendly microphone pitch detection (`I`) with a 240 ms sustain lock.

## Storage & Cache

- Progress and preferences: `$XDG_DATA_HOME/note_quiz/stats.json` (default `~/.local/share/note_quiz/stats.json`)
- Synthesized WAV feedback tones: `$XDG_CACHE_HOME/note_quiz/tones_v1/` (default `~/.cache/note_quiz/tones_v1/`)

## Documentation

- [docs/architecture.md](docs/architecture.md) — architecture, skill levels, audio and microphone pipeline
- [AGENTS.md](AGENTS.md) — development, language, and verification guidelines for agent sessions
