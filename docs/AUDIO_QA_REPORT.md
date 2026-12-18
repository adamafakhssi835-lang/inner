# Audio QA report

## Verification levels (kept strictly separate)

| Level | Definition | Files/items at this level |
|---|---|---|
| 1. Inspected | metadata + signal measurement | **109 of 109** |
| 2. Auditioned | recording played and heard | **0** |
| 3. Integrated | wired to a gameplay event | **4 beds** |
| 4. Gameplay-verified | confirmed to play during gameplay | **1 of 4**, and only partially (see the caveat below) |

### Caveat on the one gameplay-verified bed

The same record that proves playback also reports `db: -69.1` at measurement
time. The bed's fade-in is tween-driven and tweens advance per frame; the test
blocks the frame loop with `OS.delay_msec(300)` to let audio run, so the fade had
not been applied when the level was read. In real play frames run and the fade
reaches -19 dB, but **that has not been verified** — the level the player would
hear is **NOT VERIFIED**. What is verified is narrower and exact: the stream is
loaded, the player is running, and its playback position advances.

## Test results

| Test | Method | Result |
|---|---|---|
| Every room maps to a bed that exists on disk | automated | **PASS** |
| Bed stream loads into the player | automated | **PASS** |
| Bed player is running with advancing position | automated, run `50390723393` | **PASS** (hall): `playing=true pos=0.467s`, 219 checks / 0 failed |
| Study / family / room17 beds start | automated | **NOT VERIFIED** |
| Beds stop on room leave, no duplicates | code review only | **NOT VERIFIED** |
| Mix balance | listening | **NOT VERIFIED** |
| Noise floor after +28/+35 dB gain (hall, room17) | listening | **NOT VERIFIED** |
| Ducking | not implemented | **N/A** |
| Windows build playback | no build exists | **NOT VERIFIED** |
| Real hardware (FPS, audio latency) | none | **NOT VERIFIED** |

## Honest completion statement

The audio integration task is **not complete** under the rule in the brief. Four
of its five conditions cannot be met in this environment: nothing can be
auditioned, the mix cannot be listened to, and no gameplay audio can be recorded
or verified by ear.

What is defensible: the four beds are genuinely processed, genuinely wired, and
one of them is provably running inside the game with a playback position that
advances. Everything else in audio remains at level 1.
