# Listening log

## Method

**No playback tool was used, because none exists in this environment.** There is
no audio output device, no speaker, and no way for me to perceive sound. I did not
run `pw-play`, `aplay`, `ffplay` or any equivalent, and no listening was
performed by a human either.

Consequently: **zero files are marked Auditioned.** Everything below is Inspected
only — metadata and signal measurements. This file exists to make that fact
auditable rather than to imply otherwise.

## What was actually done to each file

Decoded with ffmpeg to 44.1 kHz mono PCM and analysed with numpy FFT: duration,
peak dBFS, RMS dBFS, spectral centroid, band energy (0-250 Hz, 250-2000 Hz,
2-20 kHz), onset count and rate, DC offset, and clipping fraction. That is enough
to separate a one-shot from a continuous bed and a rhythm from a drone. It is not
enough to know what a sound *is*, and it says nothing about whether it sounds
good.

## Per-file record (template, honestly filled)

| Field | Value |
|---|---|
| Exact filename | see `AUDIO_INVENTORY.md` (109 files, listed verbatim) |
| Duration | measured, see inventory |
| Successfully played? | **NO** — no playback facility |
| Auditioned fully / partially | **NEITHER** |
| Actual sound heard | **NOT KNOWN** — this field cannot be filled |
| Audio quality observations | **NOT KNOWN** — only measured defects recorded |
| Unwanted noise/silence/distortion | measured defects only: 3 silent files, 6 near-full-scale files, 4 very quiet files |
| Decision | **Requires Further Evaluation** for every group |
| Explanation | a decision on character cannot be made from measurements |

## Measured defects (these are facts, not judgements)

1. `An old Victoria …14-52-22 / …14-52-30 / …14-55-37 (2)` — silent for the
   whole 30 s (peak -54 dBFS, RMS about -67 dBFS).
2. `New sfx node (5)` — peak 0.0 dBFS; `(10) (11) (14) (19) (6)` between -0.3 and
   -1.3 dBFS: six files at or near full scale.
3. `A_realistic_analog_d_#1..#4` — peaks -35 to -43 dBFS, unusable without about
   30 dB of gain.
4. `A_realistic_close_re_#1..#4` — each exists as a 4 s and a 15 s version with an
   18 dB spread inside the group.
