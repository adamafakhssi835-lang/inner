# TESTING REPORT — THE LAST FRAME, Phase 1

This report records only tests that were **actually executed**. Every number below comes
from a real run log kept in the repository's CI output (`ci_out/`) or is reproduced in this
repository (see `docs/screenshots/` and `tests/`).

---

## 1. Test environment — what was and was not available

| Aspect | Reality during development |
|---|---|
| Engine used for every run | **Godot 4.3 stable** (`4.3.stable.official.77dcf97d8`), official Linux x86_64 build, downloaded by the CI workflow from the GitHub release page |
| Machine | GitHub Actions `ubuntu-22.04` runner (2 vCPU), **no GPU**, **no sound card** |
| Display | `Xvfb` virtual display 1280×720×24 |
| Renderer | OpenGL 4.5 Compatibility, **Mesa llvmpipe** (software rasteriser, LLVM 15) |
| Audio driver | ALSA fails to open a card, Godot falls back to the **dummy audio driver** (expected in CI) |
| Local sandbox | The development sandbox could not run Godot (binary download blocked, no package). All engine execution happened in the CI job on the branch. |

**What that means for the results:** script correctness, gameplay logic, UI layout, real
rendered screenshots and resource loading are genuinely verified. **Windows hardware
behaviour, real GPU frame rate and audible audio output are not verified** (see §5).

---

## 2. Pipeline (`.github/workflows/ci.yml`, job `verify`)

Every push to the branch runs, in order:

1. **Install** Godot 4.3 + Xvfb + Mesa (GL software rendering).
2. **Import (headless)** — `godot --headless --path . --import`.
3. **Static parse check** — `tests/gd_parse_check.py`, gdtoolkit parser over every `.gd`.
4. **End-to-end playthrough** — `tests/e2e_playthrough.tscn` under Xvfb + llvmpipe, 240 s timeout.
5. **Boot smoke** — the real main scene for 240 frames (~6 s), must exit 0 with no script errors.
6. **Publish** `ci_out/` (logs + screenshots) back to the branch as a CI commit.

The exit code of steps 4 and 5 **fails the job**; the workflow therefore goes red on any
failing check (this was deliberately tightened after an early run where a timeout was
reported as "success").

---

## 3. Results of the final verified run

| Step | Result | Evidence |
|---|---|---|
| Import (headless) | **Pass** — Godot banner only, no import errors | `ci_out/import.log` |
| gdtoolkit parse check | **Pass** — *checked 34 files, 0 with parse errors* | `docs/verification/parse_check.log` |
| End-to-end playthrough | **Pass** — `E2E SUMMARY: 90 checks, 0 failed`, exit code 0 | `docs/verification/e2e_results.txt`, `ci_out/e2e_results.txt` |
| Boot smoke (main scene, 240 frames) | **Pass** — exit code 0, no `SCRIPT ERROR` | `ci_out/boot.log`, `ci_out/boot_exit.log` |

Runtime logs contain only environment noise: `libpulse.so.0: cannot open shared object
file`, ALSA "cannot find card '0'", `Condition "status < 0" is true … audio_driver_alsa.cpp`
(the dummy-driver fallback) and `ObjectDB instances leaked at exit` /
`N resources still in use at exit` (Godot's normal shutdown note for autoload-held
resources; not a script error). No `SCRIPT ERROR:`, no `Parse Error`, no missing-resource
error appears in either log.

A verbatim snapshot of the final run's logs is kept in `docs/verification/` (CI output
is otherwise only published to the branch's `ci_out/` folder).

### End-to-end check list (all 90 passed; excerpt of the grouped results)

| Area | Checks (all PASS) |
|---|---|
| Boot / menus | boots to title (mode 0) · new game shows intro card (mode 1) · intro closes into gameplay (mode 2) |
| Movement & camera | WASD moves the player (1.70 m) · walls/furniture block movement (clamped at z = −3.08) · mouse motion rotates the view (Δyaw −0.264 rad) |
| Interaction | crosshair targets the desk · prompt appears · E opens observation note (mode 3) · E closes note · prompt hides with no target · crosshair targets the study door · locked door explains itself |
| Documents | pinned notice → reader (mode 7) → closes to play · notice surfaces evidence as NEW · notice recorded · letter opens · ledger opens · coroner's slip opens · wire recorder opens as a transcript |
| Pickups & gallery | archive print enters the gallery · print shows its note · print surfaces evidence · picked-up print leaves the desk · corridor photo enters the gallery |
| Photography | F enters photo mode with viewfinder (mode 4) · viewfinder frames `cp_study`, `cp_portrait`, `cp_clock`, `cp_window` · captures store `photo_study_current`, `photo_portrait_4`, `photo_clock`, `photo_window` · contradiction surfaces after the study capture · gallery holds six photographs (2 prints + 4 exposures) · F lowers the camera (mode 2) |
| Journal | TAB opens journal (mode 5) · lists photographs · lists 4 documents + 1 recording · evidence items open and file (7 pending opened) · registry holds 9 discovered items · closes to play |
| Comparison — chair | available once both photos exist · opens from a marked pair (mode 6) · resolves `puzzle_chair` · confirm locked before enough details · asks for 2 ticked details · 1 tick is not enough · unlocks after 2 · wrong detail (`lamp`) ruled out, puzzle stays open · mixed set rejected and wrong detail ruled out · after 4 rule-outs one detail remains, threshold shrinks to 1 · chair orientation solves it · deduction evidence filed · screen stays open after confirming · **solved deduction can be read back in the comparison screen** |
| Environmental change | triggers after the deduction (waited 0.4 s inside the wait window) · door unlocks · **framed portrait texture actually swapped to three figures** (`res://assets/photographs/photo_family_after.jpg`) · comparison returns to the journal · journal returns to play |
| Changed portrait | targetable · describes the change · surfaces evidence · re-shooting updates the exposure to `photo_portrait_3` |
| Comparison — portrait | becomes available after the change · resolves `puzzle_portrait` · threshold is 1 · confirm unlocks after one tick (`housekeeper`) · puzzle solved, `ev_photo_absence` pending · closes to gameplay |
| Door & ending | unlocked door targetable · E opens the door (hinge animation waited 1156 ms) · walking through reaches the ending (mode 9) · completion flag set |
| Save / load | save writes a file · load restores puzzles, gallery, evidence (pending), documents, play time (21.9 s), returns to gameplay (mode 2) |

The full, per-check output is in `docs/verification/e2e_results.txt` (verbatim copy of the
final run's `ci_out/e2e_results.txt`; CI regenerates that file on every run, so numbers
such as the
load-restore play time or the door hinge wait can differ by a few hundred ms between runs).

### Screenshots

The e2e test writes **30 named screenshots** to `ci_out/shots/` via
`get_viewport().get_texture().get_image().save_png(...)` — real frames from the running
game, not mock-ups. 20 of them are copied into `docs/screenshots/`:

```
01_title            02_intro            03_spawn_view       04_prompt_desk
06_door_locked      07_reader_notice    10_reader_recording 11_viewfinder
13_viewfinder_portrait  14_journal_evidence  16_journal_documents
18_comparison_open  19_comparison_wrong 21_comparison_solved
23_portrait_changed 24_comparison_solved_read 27_comparison_portrait
28_door_unlocked_prompt  29_door_open   30_ending
```

Each was opened and inspected during development. What they confirmed visually:
title card, intro card, lit study from the spawn point, desk prompt pill, locked-door
note, notice reader, complete recorder transcript, viewfinder with `SUBJECT:` label,
three-figure portrait after the change, journal evidence/documents tabs, comparison screen
in its wrong-tick / solved / read-back states, the unlocked-door prompt, the open door
looking into the corridor, and the ending card with the run statistics.

---

## 4. Defects found during verification and their fixes

The first working build of the e2e test passed 34 of 55 checks; the failures were real
gameplay defects, not test noise. Each was fixed and re-verified:

| Run (GitHub Actions) | Checks | Failed | What failed | Fix |
|---|---|---|---|---|
| 49652167928 | 55 | 21 | crosshair hit the chair/`null` instead of desk, door, notice, letter, archive print; journal document/evidence counts off; comparison `_open_screen` crashed on a nil label; chair puzzle never solved; watchdog 60 s exceeded | interactable Areas repositioned; comparison open path no longer touches verdict labels |
| 49652759671 | 75 | 23 | desk still occluded; archive print evidence/hide flags; `EvidenceManager.is_puzzle_solved` (no such method) in the test; door aimed at the portrait | `hide_on_take` + evidence IDs on pickups; test uses `GameState.is_puzzle_solved`; aim helper uses the interactable's own shape position |
| 49653530600 | 79 | 19 | **puzzle dead-end**: after wrong ticks were ruled out the threshold stayed at 2 with only 1 detail left → unsolvable | threshold = `clampi(mini(base, remaining), 1, base)`; test rewritten to cover elimination |
| 49653898995 | — | compile | `var base := max(1, x)` → Variant inference treated as error under project warnings | all `max/min/clamp/lerp/abs` → typed `maxi/mini/clampi/maxf/lerpf/absf` |
| 49654646173 | 84 | 8 | desk area still behind the chair's area; portrait puzzle pointed at a non-existent photo id `photo_portrait_now` with threshold 5 on a 4-detail case; door hinge not finished inside 30 frames on llvmpipe; load check tested `is_discovered` for an item that is legitimately *pending* | desk got two front volumes beside the knee-hole; `puzzle_portrait.json` → `right_id: photo_portrait_3`, `approval_threshold: 1`; test waits on the hinge; load check accepts pending |
| 49655123257 | 87 | 1 | only the optional portrait puzzle still failed, reason unknown | test instrumented (threshold, confirm state, verdict text) |
| 49655216608 | 87 | 1 | **environmental change never rendered**: `PortraitInteractable._ready` cached the `Picture` quad before the room builder attached it, so the texture swap silently did nothing even though the flag was set. Added an e2e check on the actual texture path — it now passes; the single remaining failure was still the portrait puzzle | picture reference resolved lazily (`_resolve_picture()`) |
| 49655603736 | 89 | 2 | instrumentation showed why: the second comparison opened with **stale per-case state** — attempts counter and verdict text from the chair puzzle leaked into the portrait puzzle ("Attempt 5", rejected). The door check was also flaky (fixed 30-frame wait) | `_clear_case_state()` called on open / swap / picker change; choices validated against the current puzzle; door check waits for the hinge (up to 6 s) |
| 49655922296 | 89 | 0 | — | **first fully green run** |
| 49656482339 | 89 | 0 | — | still green after UI polish (toast width, book colours, HUD corner label hidden while the viewfinder is up) |
| 49656865594 | 89 | 0 | — | still green after recorder-transcript pacing fix |
| 49658083631 | **90** | 0 | — | still green after the docs commit and the comparison read-back fix (new check: "solved deduction can be read back in the comparison screen"); **final verified baseline**, logs copied to `docs/verification/` |

Two additional defects were found by *looking at the screenshots* of a green run and
fixed afterwards: evidence list rows overlapped their `[TYPE]` tag on long titles
(now a two-line row: title, then type tag in smaller type), and pressing `E` on a
solved comparison overwrote the confirmed verdict with the neutral observation text
(now the verdict stays until the player ticks/unticks, and `E` re-reads the filed
deduction). The last run above verifies both fixes.

Additional polish fixes made from looking at screenshots (not test failures):
the long HUD corner label was squeezed into a narrow column and rendered vertically → the
toast panel no longer calls `reset_size()`; the corner label is hidden while the viewfinder
is up; library book spines were desaturated; the recorder transcript reveals line by line
at a readable pace (test waits for the full reel before its screenshot).

---

## 5. Acceptance checklist

| # | Acceptance item | Status | How it was verified |
|---|---|---|---|
| 1 | Project opens in Godot 4.3 and launches to the main scene | **Verified in CI** (headless import + boot smoke under Xvfb) | `ci_out/import.log`, `ci_out/boot.log` |
| 2 | Move / look with WASD + mouse | **Verified** | e2e "WASD movement moves the player", "mouse motion rotates the view" |
| 3 | Collision with walls and furniture | **Verified** | e2e "walls / furniture block movement" (player stopped at z = −3.08 against the desk) |
| 4 | Interaction prompt on target within range | **Verified** | e2e prompt checks + screenshot `04_prompt_desk.png` |
| 5 | Photo mode with viewfinder, capture indicator | **Verified** | e2e "F enters photography mode with viewfinder" + `11_viewfinder.png`, `13_viewfinder_portrait.png` |
| 6 | Capture stores photo in gallery | **Verified** | e2e capture checks; gallery count = 6 |
| 7 | Gallery viewable in journal | **Verified** | e2e journal checks + `16_journal_documents.png` / `23_portrait_changed.png` |
| 8 | Compare two photos | **Verified** | e2e comparison checks + `18_comparison_open.png` |
| 9 | Solve first puzzle by deduction (no guess) | **Verified** | e2e elimination path (4 rule-outs → threshold 1 → solve) |
| 10 | Evidence registered centrally | **Verified** | e2e evidence counts (9 discovered, pending/filed transitions) |
| 11 | Journal shows documents, photographs, evidence | **Verified** | e2e journal checks + `14_journal_evidence.png` |
| 12 | Scripted environmental change | **Verified** | e2e texture-path check + `23_portrait_changed.png` |
| 13 | Wooden door unlocks and opens | **Verified** | e2e "E opens the unlocked door" + `28_door_unlocked_prompt.png`, `29_door_open.png` |
| 14 | Reach the ending | **Verified** | e2e "walking through the open door reaches the ending" (mode 9) + `30_ending.png` |
| 15 | No critical runtime errors | **Verified in CI logs** (no `SCRIPT ERROR`; only dummy-audio + exit-leak notes) | `ci_out/e2e.log`, `ci_out/boot.log` |
| 16 | Acceptable performance (30 FPS on i5-6300U / integrated) | **NOT VERIFIED** — see below | — |
| 17 | Audio audible | **NOT VERIFIED in CI** (no sound card); the WAVs exist, load and play through Godot's audio server (shutter/cue paths execute without error under the dummy driver) | — |
| 18 | Windows build | **NOT VERIFIED** — no export preset committed, no Windows machine available | — |

### Honest note on performance

The only frame-rate evidence available is the CI run under **llvmpipe software rendering**
on a shared 2-vCPU runner, where the 90-check playthrough plus 30 PNG captures plus a
multi-second wait takes roughly 50 s wall-clock including engine start-up — an environment
far slower than any real GPU and therefore *not* a valid FPS measurement. No FPS figure is
claimed. What *was* done to meet the budget: GL Compatibility renderer, a single directional
light with one 1024-px orthographic shadow map, three shadowless omni lights, a flat
ambient colour, filmic tonemapping with a tiny saturation/contrast adjustment and very low
-density fog, no glow/SSAO/DOF/volumetrics, no MSAA and no anisotropic filtering, 22 kHz
mono audio, ~3.7 MB of assets, low-poly procedural geometry, a 40-instance MultiMesh for
dust, and four Area3D capture points. The frame-rate target should be measured on the
target laptop before Phase 2 work starts (see `docs/NEXT_STEPS.md`).

---

## 6. How to reproduce

Locally, with Godot 4.3 on `PATH` as `godot`:

```bash
# parse check (needs pip install gdtoolkit)
python3 tests/gd_parse_check.py

# full automated playthrough (needs a display; on headless Linux use xvfb-run)
godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/e2e_playthrough.tscn
echo $?          # 0 = all checks passed, 1 = failure, 124 = timeout

# normal boot smoke
godot --path . --rendering-driver opengl3 --resolution 1280x720 --quit-after 240
```

Outputs: `ci_out/e2e_results.txt` (one line per check + summary), `ci_out/shots/*.png`
(30 screenshots), `ci_out/e2e.log`.
