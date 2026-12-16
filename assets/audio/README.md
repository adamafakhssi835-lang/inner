# Audio — original assets

Every file in this folder was synthesised from scratch for THE LAST FRAME by a small
Python script (`tools/asset_sources/make_audio.py`: additive sine voices + filtered noise
+ simple envelopes). No third-party samples, recordings or libraries were used, so the
files carry no external licence.

| File | Role | Length |
|---|---|---|
| `ambience_room.wav` | Soft room tone with slow breathing swell, a faint mains hum and three distant creaks. Looped at runtime. | 20 s |
| `wind_outside.wav` | Filtered wind with slow gusts and a thin whistle. Looped at runtime. | 15.5 s |
| `shutter.wav` | Camera shutter: two mechanical clicks, body thump, tiny ring. | 0.32 s |
| `capture_cue.wav` | Short confirm tone when an exposure is accepted. | ~0.4 s |
| `step_wood_1..4.wav` | Soft wooden floor footsteps (thud + noise + occasional board creak). | 0.34 s each |
| `pickup_paper.wav` | Paper lift (used for prints, letters, the blueprint). | 0.55 s |
| `paper_rattle.wav` | Opening the journal, the recorder, the window. | 0.40 s |
| `recorder_click.wav` | Spool recorder transport click (listen again / stop). | ~0.2 s |
| `latch.wav` | The brass latch letting go when the papered-over door splits. | ~0.3 s |
| `door_open.wav` | Stick-slip hinge creak, latch, low thunk. | 1.9 s |
| `whisper_swell.wav` | Low airy swell on the chapter-complete card. | ~1.5 s |
| `discovery_cue.wav` | Restrained three-note felt-piano style cue when a deduction is confirmed. | 2.8 s |
| `clock_tick.wav` | Single tick for inspecting the stopped clock. | 0.09 s |
| `knock.wav` | Three muffled knocks. | 1.3 s |
| `photo_reveal.wav` | Soft swell when an exposure is added to the gallery. | 0.6 s |
| `ui_click.wav`, `ui_open.wav` | Minimal interface ticks. | 0.07–0.22 s |

The generator script is in `tools/asset_sources/`; the WAVs here are the canonical assets.
They are mono, 22 050 Hz, 16-bit PCM. The audio layer runs on Godot's dummy driver in CI
(no sound card).
