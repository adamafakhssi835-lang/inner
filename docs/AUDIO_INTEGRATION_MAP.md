# Integration map

## Selected recordings

| Game file | Path | Played by | Trigger | Bus | Level | Loop | Gameplay-verified |
|---|---|---|---|---|---|---|---|
| `main_hall.ogg` | `res://assets/audio/ambience/` | `AudioManager._apply_room_bed()` | room change to `hall` | Ambient | -19 dB (+ ambience slider) | loop | **started, position advances** (automated, run `50390723393`) |
| `photo_study.ogg` | same | same | room change to `study` | Ambient | -19 dB | loop | **NOT VERIFIED** |
| `family_room.ogg` | same | same | room change to `family` | Ambient | -19 dB | loop | **NOT VERIFIED** |
| `room17.ogg` | same | same | room change to `room17` | Ambient | -19 dB | loop | **NOT VERIFIED** |
| exterior wind (existing) | `assets/audio/wind_outside.wav` | `start_ambience()` | entrance | Ambient | room profile | loop | NOT VERIFIED (pre-existing, unchanged) |

## What the automated check proves and does not prove

The end-to-end suite now calls the bed switch, waits 300 ms, and asserts that the
player reports `playing == true` **and** a playback position greater than zero.
That is evidence the engine is running the stream inside the game loop.

It is **not** evidence that anyone heard it, that it is at a sensible level
against the rest of the mix, or that it suits the room. Those remain open.

It also does not prove the fade-in reaches its -19 dB target: the same record
reports `db: -69.1` because the test blocks the frame loop and tweens only
advance per frame. Real playback would complete the fade; unverified.

## Unintegrated

105 measured files (see `AUDIO_INVENTORY.md`) are not referenced by any script.
None of them are integrated, by instruction.
