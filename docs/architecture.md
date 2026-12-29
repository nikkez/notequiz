# Nuottivisa — Architecture

Technical reference for `note_quiz` (`/home/nikke/repos/notequiz`), a standalone Blood GUI treble-clef note reading trainer.

## Runtime Data Flow

```mermaid
flowchart LR
    Input["Keyboard / Piano / Mouse"] --> Runner["ui.app.Runner (main.blood)"]
    Mic["MicCapture (mic.blood, 25 ms poll)"] -->|"runner.send(MicUpdate / Guess)"| Runner
    Runner --> Reducer["on_at_cmds reducer"]
    Reducer --> View["draw + paint_staff (staff.blood)"]
    Reducer --> Store["save_stats_to (storage.blood)"]
    Reducer --> Audio["SoundPlayer (sound.blood)"]
    Audio -->|"mute_until echo window"| Mic
```

- `on_at_cmds` is a pure state transition given `now_ns: u64`, which lets tests drive time deterministically without sleeping.
- `AppState` wraps `State` with `save_path` and `pending_sound: SoundReq`; `app_update` saves stats on relevant messages and emits sound requests consumed outside the callback loop by linear `SoundPlayer`.
- `MicCapture` lives beside `SoundPlayer` in `main()` and is closed with `defer MicCapture.close(move mic)`.

## Pedagogy & Skill Levels (`levels.blood`, `stats.blood`)

Notes span 13 diatonic treble-clef steps (`C4` = `0` through `A5` = `12`). Recognition time is measured with monotonic `std.sys.Clock` and tracked per note via an exponential moving average (`ema_ms`).

| Level | Name | Note pool | Target EMA | Min hits | Max weight |
| --- | --- | --- | --- | --- | --- |
| 1 | `Kiintopisteet` | `C4, G4, C5, F5` (4) | `≤ 1400 ms` | `2` | `35` |
| 2 | `Alarekisteri` | `C4–G4` (5) | `≤ 1300 ms` | `2` | `30` |
| 3 | `Koko viivasto` | `E4–F5` (9) | `≤ 1200 ms` | `2` | `28` |
| 4 | `Koko G-avain` | `C4–A5` (13) | `≤ 1100 ms` | `2` | `25` |
| 5 | `Sujuvuus` | `C4–A5` (13) | `≤ 850 ms` | `3` | `18` |
| Free (`0`) | `Vapaa harjoitus` | `C4–A5` (13) | `≤ 1000 ms` | `2` | `25` |

- **Sequential unlock:** Levels 1–5 unlock in order when every note in the active pool satisfies `hits >= min_hits`, `ema_ms <= target_ms`, and `weight() <= max_weight`. Completing a level plays `fanfare.wav`.
- **Adaptive selection:** Higher weight is assigned to unseen, missed, skipped, or slow notes, always staying inside the active level pool.
- **Guided runs & rescue:** Pressing `R` builds a 3–4 note ascending/descending run containing the hardest note in the active level. Solving a single note after 2+ misses (or skipping it) queues a struggle rescue run containing that note.
- **Melodic 4-note phrases (`phrases.blood`):** A curated catalog of 79 C-major / A-minor 4-note motifs (with no adjacent repeated pitch classes so guitar/mic input stays clean). Phrases appear both adaptively mixed into normal practice and exclusively in `Fraasit (L)` mode (`phrase_mode`). Completing all 4 notes displays a summary and replays the melody smoothly via `phrase_play.wav`.
- **Smart fluent play-through (`Sujuva (V)`, `FluentMatcher` in `phrases.blood`):** When `fluent_practice` is enabled (default `true`), completing a melodic phrase with any miss or hesitation (`gap > 1500 ms` or `total > 4500 ms`) transitions to a teal-accented fluent stage after replaying the reference melody. A 4-slot sliding-window matcher detects a clean, smooth play-through (`gap <= 1500 ms`, `total <= 4500 ms`) even after warm-up noodling, pauses, or restarts — without altering accuracy stats or echo-muting the microphone between notes. A clean, fluent first reading pass is accepted immediately.
- **Keep-awake & inactivity pause (`awake.blood`):** Holds an OS idle/sleep inhibitor (`systemd-inhibit`, `caffeinate`, or `SetThreadExecutionState`) and pokes `xset s reset` / `xdg-screensaver reset` every 25 s on Linux while practice is active. After 2 minutes (`IDLE_PAUSE_NS`) without user input or a detected microphone note, the app enters `paused` state (`Tauolla`), releases the inhibitor so the display may sleep, and resumes automatically on any note or input.
- **Landmark guides (`K`):** Overlays anchor hints on the staff; guides also appear automatically after a miss on the current note.
- **Wrong-note ghost (`staff.blood`):** Incorrect guesses (and non-matching notes in fluent stage) display a translucent gray dashed ghost note (with `#` accidental for sharps) aligned vertically with the active note until corrected or the prompt changes.

## Audio Synthesis & Playback (`sound.blood`)

- Uses `pkg/audio` `FmVoice` + `encode_wav_mono_i16` at `44_100 Hz` mono PCM16.
- Caches 36 WAV files under `$XDG_CACHE_HOME/note_quiz/tones_v1/` (fallback `~/.cache/note_quiz/tones_v1/` or `$LOCALAPPDATA`):
  - `note_0.wav` .. `note_12.wav` — clean feedback tones (played on correct answer; display itself is silent)
  - `wrong_c_0.wav` .. `wrong_c_21.wav` — wobbly sour tone at the nearest-octave wrong chromatic pitch
  - `fanfare.wav` — ascending C-major arpeggio (`C5–E5–G5–C6`) for level-ups
  - `phrase_play.wav` — rendered on demand when a 4-note melodic phrase is completed (atomically replaced before playback)
- Playback spawns a single non-blocking `std.sys.IoChild`:

| OS | Player command candidates |
| --- | --- |
| Linux | `pw-play`, `paplay`, `aplay -q` |
| macOS | `afplay` |
| Windows | `powershell` `Media.SoundPlayer` |

## Microphone / Guitar Pitch Detection (`mic.blood`)

Pure-Blood YIN pitch tracking (`audio.YinDetector`) detects pitch class (`C–H`) in **any octave** so guitar (written one octave above sounding pitch), piano, and voice work out of the box.

- **Detector:** `MIC_SAMPLE_RATE = 22_050`, `MIC_MIN_HZ = 75.0` (covers guitar low `E2 = 82.4 Hz`), `MIC_MAX_HZ = 1200.0`, `MIC_WINDOW = 1024`, `MIC_HOP = 441` (20 ms).
- **Anti-brush filtering:**
  - `MIC_RMS_GATE = 0.032` / `MIC_RMS_RELEASE = 0.016` (ignores soft accidental touches)
  - `MIC_MIN_CLARITY = 0.85`, `MIC_MAX_CENTS = 35`
  - `MIC_STABLE_HOPS = 12` (12 × 20 ms = **240 ms** of sustained stable pitch before locking a guess; surfaced live via `hold_pct` and the **Lukitaan** bar)
  - `MIC_ONSET_RATIO = 1.65` (re-arms on fresh pluck while ringing)
- **Echo avoidance:** Playing a clean/wrong tone calls `mute_until` for `750 ms` (`950 ms` for fanfare, `1350 ms` for a completed melodic phrase replay).
- **Raw mono `s16le` capture subprocess:**

| OS | Capture command candidates |
| --- | --- |
| Linux | `pw-record --raw --format s16 --rate 22050 --channels 1 --latency 25ms -`, `parec --raw --format=s16le --rate=22050 --channels=1 --latency-msec=25`, `arecord -q -t raw -f S16_LE -r 22050 -c 1` |
| macOS | `ffmpeg -f avfoundation -i :0 -ac 1 -ar 22050 -f s16le pipe:1` |
| Windows | `ffmpeg -f dshow -i audio=default -ac 1 -ar 22050 -f s16le pipe:1` |

## Persistence & Environment Variables

- **Stats file:** `$XDG_DATA_HOME/note_quiz/stats.json` (fallback `~/.local/share/note_quiz/stats.json` or `$LOCALAPPDATA`), written atomically via `.tmp` + `rename`, `schema_version: 1`.
- **Persisted fields:** `correct`, `attempts`, `streak`, `best_streak`, `total_solved_ms`, `best_rt_ms`, `show_guides`, `sound_enabled`, `piano_mode`, `phrase_mode`, `fluent_practice`, `active_level`, `unlocked_level`, `notes[13]`.
- **Not persisted:** `mic_mode`, transient mic status/readings, `paused`, and transient fluent play-through progress.
- **Env vars:**
  - `BLOOD_NOTE_QUIZ_MUTE=1` — disables sound playback, mic capture, and keep-awake (used in headless renders/tests).
  - `BLOOD_NOTE_QUIZ_NO_MIC=1` — disables mic subprocess spawning only.
  - `BLOOD_NOTE_QUIZ_NO_AWAKE=1` — disables OS sleep/screensaver inhibition only.

## Potential Future Directions (Not Implemented)

- Exact guitar-octave matching mode (`written note − 1 octave`) alongside any-octave mode.
- Bass clef (`F-avain`) and selectable clef modes.
- Accidentals (`#` / `♭`) and key signatures.
- In-UI microphone sensitivity / sustain duration tuning (currently constants in `mic.blood`).
- Configurable audio input device selection for multi-interface setups.
