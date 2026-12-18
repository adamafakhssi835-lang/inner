# Audio report — Chapter 01 (Phase 2.5.6)

## A. Inventory (measured with ffmpeg, this environment)

| file | dur | sr | ch | peak dBFS | rms dBFS | size |
|---|---|---|---|---|---|---|
| `ambience_room.wav` | 20.0s | 22050 | 1 | -5.2 | -19.0 | 861kB |
| `capture_cue.wav` | 0.9s | 22050 | 1 | -7.5 | -20.5 | 38kB |
| `clock_tick.wav` | 0.1s | 22050 | 1 | -6.9 | -24.7 | 3kB |
| `discovery_cue.wav` | 2.8s | 22050 | 1 | -2.9 | -14.8 | 120kB |
| `door_open.wav` | 1.9s | 22050 | 1 | -1.9 | -20.9 | 81kB |
| `knock.wav` | 1.3s | 22050 | 1 | -2.9 | -21.1 | 56kB |
| `latch.wav` | 0.7s | 22050 | 1 | -4.2 | -21.5 | 30kB |
| `paper_rattle.wav` | 0.4s | 22050 | 1 | -8.0 | -24.9 | 17kB |
| `photo_reveal.wav` | 0.6s | 22050 | 1 | -9.1 | -24.1 | 25kB |
| `pickup_paper.wav` | 0.5s | 22050 | 1 | -6.0 | -24.0 | 23kB |
| `recorder_click.wav` | 0.3s | 22050 | 1 | -5.2 | -27.8 | 12kB |
| `shutter.wav` | 0.3s | 22050 | 1 | -0.9 | -22.9 | 13kB |
| `step_wood_1.wav` | 0.3s | 22050 | 1 | -4.2 | -19.1 | 14kB |
| `step_wood_2.wav` | 0.3s | 22050 | 1 | -4.2 | -19.6 | 14kB |
| `step_wood_3.wav` | 0.3s | 22050 | 1 | -4.2 | -20.1 | 14kB |
| `step_wood_4.wav` | 0.3s | 22050 | 1 | -4.2 | -19.6 | 14kB |
| `ui_click.wav` | 0.1s | 22050 | 1 | -8.0 | -23.2 | 3kB |
| `ui_open.wav` | 0.2s | 22050 | 1 | -9.1 | -27.1 | 9kB |
| `whisper_swell.wav` | 2.6s | 22050 | 1 | -6.0 | -20.1 | 112kB |
| `wind_outside.wav` | 15.5s | 22050 | 1 | -6.0 | -24.5 | 667kB |
| `family_room.ogg` | 28.5s | 44100 | 2 | -20.2 | -26.9 | 338kB |
| `main_hall.ogg` | 28.4s | 44100 | 2 | -10.5 | -27.0 | 324kB |
| `photo_study.ogg` | 28.5s | 44100 | 2 | -15.8 | -27.0 | 325kB |
| `room17.ogg` | 28.5s | 44100 | 2 | -10.4 | -27.0 | 321kB |

## B. Selection

**Used:** the 20 original project WAVs keep their assignments (they were already
chosen for the game and measured clean: -9 to -22 dBFS peaks, no clipping).

**Added:** four processed beds from the supplied ElevenLabs bundle:
`hall → main_hall.ogg`, `study → photo_study.ogg`, `family → family_room.ogg`,
`room17 → room17.ogg`. The entrance keeps the exterior wind bed it already had.

**Rejected:** the fifth prompt (`An old Victoria`) — three of its four takes are
silent for their entire 30 s and the fourth peaks at -31 dBFS. Also rejected:
every duplicate take of the four used prompts; only the highest-level take per
prompt was kept, because the takes differ in level by up to 12 dB and mixing
variations of the same room tone serves no purpose.

## C. Processing (measured, not estimated)

Every take: 30.0 s, stereo, MP3 128 kb/s, 44.1 kHz. Trimmed to audible bounds,
1.5 s equal-power loop crossfade, normalised to -24 dBFS RMS with a -3 dBFS peak
ceiling, encoded OGG Vorbis q5.

| bed | raw RMS | gain applied | result |
|---|---|---|---|
| family_room | -22.2 | -1.9 dB | -24.0 RMS / -17.2 peak |
| photo_study | -37.3 | +13.4 dB | -24.0 RMS |
| main_hall | -52.4 | +28.4 dB | -24.0 RMS |
| room17 | -58.3 | +34.6 dB | -24.0 RMS |

**Known consequence:** the last two needed 28 and 35 dB of gain. That lifts their
recorded noise floor into audibility alongside the room tone. Whether it reads as
air or as hiss is a listening judgement that has not been made — see section E.

## D. Architecture

- Buses: `Ambient`, `SFX`, `UI`, `Voice` (Phase 2.5.5), limiter on Master.
- `ROOM_BEDS` maps room id → bed file; `bed_file_for()` is the only lookup.
- Two bed players; a room change fades the outgoing bed out over 1.4 s while the
  incoming fades in, then stops the outgoing one. Two beds are never both at full
  level, and a missing file leaves the transition intact rather than breaking it.
- The bed follows the ambience slider (`set_volumes`) and is muted at zero.
- Beds are `AudioStreamOggVorbis.loop = true`.

## E. Testing

| Test | Method | Result |
|---|---|---|
| Every room has an existing bed | automated, run `50386778649` | **PASS** (`entrance:wind hall:main_hall study:photo_study family:family_room room17:room17`) |
| Suite | automated, 217 checks | **PASS**, 0 failed |
| Parse/static | gdtoolkit, 41 files | **PASS**, 0 errors |
| Bed actually audible in game | listening | **NOT TESTED** — this environment has no audio output and I cannot hear |
| Noise floor acceptable after +35 dB | listening | **NOT TESTED** — same reason |
| Mix balance across the chapter | listening | **NOT TESTED** |
| Windows build | — | **NOT TESTED** — no build exists |
| Real hardware performance | — | **NOT TESTED** |

## F. Limitations carried forward

1. No listening evaluation has been performed by anyone. Every number here is a
   measurement; none of it is a judgement of how the game sounds.
2. The room→prompt mapping is provisional: the ElevenLabs filenames are truncated
   at 40 characters, so the mapping was inferred from the visible words, not from
   the prompts. It is one edit in `ROOM_BEDS` to change.
3. No interaction sounds (doors, footsteps, shutter) were supplied in this bundle;
   the existing ones remain unchanged.
4. No ducking was added for the beds: they sit at -19 dB against interactions
   measured at -9 to -15 dB, and ducking without listening would be guesswork.
