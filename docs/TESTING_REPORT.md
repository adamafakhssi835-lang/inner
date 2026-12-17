# TESTING REPORT — THE LAST FRAME, Chapter 01 "The Assignment" (v0.2.0-chapter01)

Everything in this report was produced by the automated pipeline in
`.github/workflows/ci.yml`, run on GitHub Actions on every push to the branch, on the
**real Godot 4.3 stable** engine (Linux runner, Xvfb virtual display, Mesa llvmpipe
software OpenGL, 1280×720). The logs of the final green run are in
`docs/verification/`; the screenshots from the same run are in `docs/screenshots/`.

There is no Godot binary in the development sandbox, so all runtime verification happens
in CI.

---

## 1. Pipeline

| Step | What it does | Result of the final run (`50158693862` / `50159600000` series) |
|---|---|---|
| 1. Engine | `godot --version` | `4.3.stable.official.77dcf97d8` |
| 2. Import | `godot --headless --path . --import` | no import errors |
| 3. Parse check | `python3 tests/gd_parse_check.py` (gdtoolkit 4.3.4) | **40 files checked, 0 with parse errors** |
| 4. End-to-end playthrough | `xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/e2e_playthrough.tscn` | **195 checks, 0 failed**, `e2e exit code: 0`, 29 screenshots |
| 5. Boot smoke | normal `main.tscn` start, 120 frames, script errors fail the run (a boot/crash check — its wall time on software GL is not a frame-rate measurement) | `boot exit code: 0`, no script errors |

The CI workflow then commits `ci_out/` (logs + 27 screenshots) back to the branch with
`[skip ci]` so the evidence is inspectable on the branch itself.

---

## 2. End-to-end playthrough — what the 195 checks cover

`tests/e2e_playthrough.gd` is a scene-based test that instantiates the **real**
`res://scenes/main/main.tscn` and drives it through the same public API the player uses:
`Input` actions for movement/look/interact/camera/journal/pause, `player.teleport()` and
`look_at_point()` to stand where a player would stand (every stand was validated against
the actual colliders/interactable boxes before being committed), and real
`await` frames for every transition. It never reads private state to fake a result; each
check has one `PASS | … | value` or `FAIL | …` line, and the run exits non-zero on any
failure. The complete PASS list is `docs/verification/e2e_results.txt`.

| # | Group | Checks | Covered |
|---|---|---|---|
| 1 | Boot & settings | 11 | boots to title; five areas defined (`entrance, main_hall, photo_study, family_room, room17`); fresh boot has no evidence/photos; settings defaults; settings open from title; changes persist to `user://settings.cfg`; sensitivity applies to the player; "Interaction hints" toggle gates the comparison nudge; closes back to title; title controls line wraps inside the 1280 px canvas |
| 2 | New game & movement | 9 | intro card → gameplay; player starts in entrance; documents/recordings load from `data/`; unread documents hidden until read; WASD moves; walls block; mouse look rotates |
| 3 | Entrance evidence | 9 | E001 opens in reader and surfaces pending evidence; E002 blueprint; A1 dictaphone → audio transcript + audio record; front door → observation note; TAB opens/closes journal; journal opens on CONNECTIONS; `focus_evidence` selects a record |
| 3b | Journal / comparison regressions | 8 | VIEW ORIGINAL opens the reader and closing it returns to the journal; a ruled-out detail keeps its verdict on screen and inspecting another detail does not wipe it; solved comparison hides the tick hint and locks CONFIRMED; reopening a solved pair shows it as filed and `[E]` reads the deduction back; `[E]` on the filed portrait contradiction keeps `CONTRADICTION RECORDED` |
| 4 | Journal & reliability | 9 | NEW evidence defaults to `unresolved`; viewing files it; **nothing is marked manipulated automatically**; the player can explicitly mark a record `manipulated`; DOCUMENTS tab; AUDIO RECORDS tab; CONTRADICTIONS tab starts empty; PHOTOGRAPHS tab starts empty |
| 5 | Hall | 20 | entering hall sets area + entrance visited; 1974 print taken (E003, removed from table, description note); HUD corner line is hidden behind the viewfinder letterbox and comes back when the camera is lowered; `hidden door panel exists`; wall markings O1; hidden door sealed before deduction; F raises camera; capture ray hits `cp_hall`; wrong position → `REPOSITION — …`; capture from wrong position refused; capture from required position adds E004; E004 evidence registered pending; C1 surfaced; viewfinder names the subject from the correct position; re-shooting a point does not duplicate (count stays 2); RMB lowers camera |
| 6 | Comparison — missing door | 14 | opens from journal pair; detail rows wrap instead of clipping; puzzle resolves the case file; `locked_right` hint shown when no exposure exists; wrong detail ruled out and puzzle stays open; hidden door stays sealed after a wrong detail; correct deduction `door_ajars` solves it; D1 filed; screen reports `DEDUCTION CONFIRMED`; close returns to journal → gameplay; `room17_open` set; hidden door splits open (`~3.1 s` observed); player walks through into `room17`; walking back out returns to `main_hall` |
| 7 | Photography study | 7 | area set; N1 operating card; N2 photography note; `cp_photo_study` required position lies inside the study; P3 study exposure added (gallery count 3); P3 evidence (`ev_study_ready`) surfaced |
| 8 | Family room & portraits | 14 | area set; E005 left portrait note + photograph + pending evidence; note behind frame revealed; E007 read + pending; E006 right portrait + pending; portrait pair resolves its case file; screen reports **`CONTRADICTION RECORDED`** (not a solved crime); C2 surfaced; **neither portrait marked false, C2 stays `unresolved`**; verdict text states the pair does not say which was altered; CONTRADICTIONS tab lists both C1 and C2 |
| 9 | Room 17 & chapter end | 20 | re-entry possible; archive box O2; P1 1974 studio print in gallery; plate camera not ready before file + recording (early interaction gives the not-ready note naming the folder and the recording); E008 read; still not ready before final recording (the note now names only the recording); A2 played, 2 audio records kept; ready once both examined; `cp_room17` unlocked; P2 exposure added after the room opens (gallery count 7); C3 surfaced; last frame → closing note; `chapter_completed` flag; completion screen (mode 10); both puzzles on record (`solved=2`); play time tracked |
| 10 | Save / load / restart | 15 | save file written; load restores puzzles, gallery (7 photos), documents, recordings, flags; evidence states; player reliability judgement (`contradicted`); play time; loading a completed chapter returns to the completion card; **open hidden door restored**; fresh-launch CONTINUE restores the completed chapter + open door and keeps a taken print off the table; new chapter restarts cleanly; restart clears chapter state; a save written inside the door-split window still opens the wall on load |
| 11 | Pause & settings | 11 | ESC opens pause; **HUD, viewfinder and crosshair keep processing while the tree is paused** (toast animates, timers tick); LOAD disabled without a save and enabled right after SAVE, status line kept; SAVE writes the file; settings open from pause; closing settings returns to pause; resume returns to gameplay |
| 12 | Environment & windows (Stage 2) | 18 | screen-blended glow, depth fog and the FILMIC exposure read back from the live `Environment`; positional shadow atlas 2048 px with quadrants `[1, 1, 2, 2]`; exactly the five hero omnis cast shadows out of 19; for all five windows the exterior and glass quads face into the room and the glass layer matches the design (absent only at the entrance); every window throws a light shaft with a valid basis; 170 dust motes across the house; the motes drift |
| 13 | Failure paths (Phase 2.5.1b) | 10 | a written save is loadable; an unreadable save exists but is not offered; pause LOAD is disabled for an unreadable save; **LOAD refuses it without leaving the pause menu** (no paused dead-end); the refusal is explained on the status line; the player can still resume; a corrupt live save falls back to the backup copy; reader reveal tweens are released on close; a refused exposure fires no flash; title-screen messages reach a visible status line |

Group counts describe each group's narrative coverage; the machine total is `checks=195` in `docs/verification/e2e_results.txt`.

Screenshot points (27) are taken at the states listed in `docs/screenshots/README.md`,
covering title, settings, intro, all five rooms, readers, journal tabs, viewfinder
target/reposition, both comparison screens, the hidden door opening, the completion card
and the pause menu.

---

## 3. Data integrity

Checked offline against the catalogs (and asserted where practical in the e2e run):

- `data/evidence/evidence_catalog.json` — 21 unique ids, codes E001–E008, A1/A2, N1/N2,
  P1–P3, O1/O2, C1–C3, D1; no dangling `related` ids; every `source_id` resolves to a
  photograph, document, recording or puzzle.
- `data/photographs/photo_catalog.json` — 4 fixed archive prints, 3 capture points
  (`cp_hall`, `cp_photo_study`, `cp_room17`), 3 exposures; every image path exists in
  `assets/photographs/`; every evidence id referenced exists; capture points' required
  positions lie inside their areas.
- `data/documents/*.json` (6) and `data/recordings/*.json` (2) — every evidence id
  resolves; transcripts present for both recordings.
- `data/puzzles/puzzle_missing_door.json`, `puzzle_portraits.json` — left/right photo ids
  exist in the catalog; correct detail ids unique; evidence ids resolve.
- No Godot script references a removed Phase-1 asset; every `.gd` under `scripts/`,
  `tests/` parses cleanly (41/41).

---

## 4. What is NOT verified

See `docs/KNOWN_LIMITATIONS.md` §1 for the full table and consequences:

- no run on Windows / the target laptop,
- no measured frame rate on real hardware (only software rendering in CI),
- no audible check of the mix (CI audio driver is the dummy device),
- no human playthrough for pacing/difficulty/readability (e2e run takes ~25 s of game
  time through every system),
- no exported Windows build (export templates not installed here).

---

## 5. Reproducing locally

```bash
# parse check only (needs pip install gdtoolkit==4.3.4)
python3 tests/gd_parse_check.py

# full playthrough (needs Godot 4.3 on PATH, or xvfb-run on a headless Linux box)
godot --path . --resolution 1280x720 res://tests/e2e_playthrough.tscn
# → prints "E2E PASS/FAIL …" lines, writes ci_out/shots/*.png and ci_out/e2e_results.txt,
#   exits 0 only if every check passed
```

On the CI runner the same commands run with `--headless` for import and
`--rendering-driver opengl3` under `xvfb-run` for the e2e test.
