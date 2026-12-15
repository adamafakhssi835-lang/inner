# THE LAST FRAME — Phase 1 Prototype

A first-person psychological mystery built in **Godot 4.3 (GDScript, GL Compatibility)**.
Blackwood House is condemned. You have one night to photograph the first-floor study
"as found" — and the room does not agree with itself.

One room · one camera · one contradiction. Target playtime for a first-time player:
**10–15 minutes**.

| | |
|---|---|
| Engine | Godot 4.3 stable (`config/features = 4.3, GL Compatibility`) |
| Resolution | 1280×720 (canvas_items stretch, keep aspect) |
| Target hardware | Windows PC, i5-6300U / 8 GB / integrated graphics, 30 FPS target |
| Main scene | `res://scenes/main/main.tscn` |
| Version | `0.1.0-phase1` |

---

## 1. How to run

### Requirements
- **Godot 4.3** (standard build, not .NET). 4.2 or 4.4 will likely open it, but it has only been verified on 4.3.
- Windows 10/11 (the project is engine-agnostic and also runs on Linux/macOS).

### Running from the editor
1. Open Godot 4.3 → **Import** → pick `project.godot` from this folder.
2. Wait for the first import (textures, fonts, audio — a few seconds).
3. Press **F5**. The main scene `scenes/main/main.tscn` starts.

### Running a build (export)
No export preset is committed (Phase 1 is run from the editor or the command line). To
export: *Project → Export → Add… → Windows Desktop*, install the export templates for
4.3, and export. Nothing in the scripts uses `res://` writing at runtime except
`user://the_last_frame_save.json` (save file) and `res://ci_out/` (test output only).

### Command line
```
godot --path . --rendering-driver opengl3 --resolution 1280x720
```

### Automated verification
The end-to-end test drives the real main scene (see `tests/` and §6):
```
godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/e2e_playthrough.tscn
```
It prints `E2E PASS` / `E2E FAIL` lines, writes screenshots to `ci_out/shots/`, and exits
with code `0` only if every check passed.

---

## 2. Controls

| Input | Action |
|---|---|
| **W A S D** | Move (collision with walls, furniture, door) |
| **Mouse** | Look |
| **Shift** | Walk faster (sprint) |
| **E** | Interact — inspect, read, pick up, open, advance notes |
| **F** | Raise / lower the camera (photography mode) |
| **Space** or **Left mouse** | Take the photograph (camera raised) |
| **Right mouse (hold)** | Zoom the viewfinder |
| **TAB** | Investigation journal (photographs · documents · evidence) |
| **ESC** | Pause menu / close the current overlay |

All of these are named actions in the `[input]` section of `project.godot`.

---

## 3. Playing the prototype (spoilers)

<details>
<summary>Walkthrough — open only if you want the solution</summary>

1. **Read the room.** From the spawn point you face the desk. `E` on the desk gives an
   observation note. The pinned notice on the study door, the unsigned letter on the desk,
   the archive print in the desk drawer, the photograph under the window ledge, the ledger
   and the coroner's slip on the bookshelf, and the wire recorder are all readable /
   collectable with `E`. Everything you read is filed in the journal.
2. **Take a photograph.** Press `F`, frame the study corner from near the door (the
   viewfinder shows `SUBJECT: THE STUDY CORNER`), and press `Space`. You now hold two
   pictures of the same corner: the 1974 archive print, taken from the desk, and your own
   exposure (`photo_study_current`).
3. **Compare.** Open the journal (`TAB`) → *Photographs* → select the archive print →
   `COMPARE` → the comparison screen opens *THE MISSING DETAIL*.
4. **Deduce.** Tick **"The chair's orientation"** and the second detail the archive print
   and the room actually agree on (the lamp, window, clock or portrait are unchanged).
   The confirm button needs two ticked details. Wrong details are ruled out one at a time
   and the threshold shrinks to whatever is still in play, so the puzzle stays solvable
   by elimination — but it never tells you the answer before you confirm.
5. **The room answers.** The deduction is confirmed, the framed portrait on the right
   wall silently changes from four figures to three, the study door unlocks, and a
   restrained three-note cue plays.
6. **Follow the second thread (optional, completes the evidence trail).** Read the
   changed portrait, take a new exposure of it, and compare the corridor photograph
   against it in the journal → *THE MISSING FIGURE* → tick **"The housekeeper"**.
7. **Leave.** Open the door with `E` and walk into the corridor to reach the ending card.

The clock stopped at 3:17, the gate outside is chained, and the recorder insists the chair
"has always faced the window". None of it is required to finish; all of it is in the journal.
</details>

---

## 4. Systems

### 4.1 Architecture at a glance

```
autoloads (genuinely global, survive scene reloads)
  GameState        flags, clock, puzzle state, save / load, play time
  EvidenceManager  the evidence catalog, pending vs filed, related IDs
  PhotoLibrary     gallery: prints + exposures, replace/alternate image
  DocumentLibrary  readable documents + recordings, discovery state
  AudioManager     one-shot SFX pool + looping ambience + wind

scenes/main/main.tscn  (the only world scene; everything else is built from it)
  Main (scripts/main/main.gd)          mode state machine + routing
    World (StudyRoom, scripts/environment/study_room.gd)   procedural room, lighting, interactables
    Player (CharacterBody3D, scripts/player/player.gd)     controller, interact ray, capture ray
    UI (CanvasLayer with all scripted UI nodes)
```

The room is built procedurally in `study_room.gd` from primitive meshes, generated
textures (`assets/textures/`) and a handful of `StandardMaterial3D`s. There is no
external 3D asset in the project. The single `.tscn` wires the node tree; the UI screens
construct their own controls in `_ready()`.

### 4.2 Player — `scripts/player/player.gd`
- `CharacterBody3D` with a capsule, gravity, ground acceleration/friction, walk 2.4 m/s,
  sprint 3.7 m/s, mouse look with pitch clamp, subtle head-bob and footstep timing.
- Two `RayCast3D`s on the camera head:
  - **InteractRay** (3.0 m, mask `world | interactable`) → `get_focus()` returns the
    `Interactable` currently under the crosshair; the player emits `focus_changed` and
    `interact_requested`. **The player knows nothing about specific objects.**
  - **CaptureRay** (9.0 m, mask `world | capture_point`) → while the camera is raised it
    reports the `CapturePoint` in frame via `capture_focus_changed(point_id)`.
- `teleport(pos, yaw, pitch)` and `look_at_point(pos)` exist for tests.
- Signals: `focus_changed(target)`, `interact_requested(target)`, `capture_focus_changed(point_id)`.

### 4.3 Interaction — `scripts/interaction/`
- `Interactable` (Area3D, layer 2): `prompt_text`, `action_label`, `enabled`,
  `hide_after_use`, `disabled_message`, `interact(by)` → emits `interacted(by)`; subclasses
  override `_on_interact`.
- Variants: `FlavorInteractable` (note text), `ReadableInteractable` (opens the reader or
  adds a pickup), `DoorInteractable` (locked/unlocked, hinge animation), `PortraitInteractable`
  (listens for the environmental change).
- Adding a new interactable = place an `Area3D` + a `CollisionShape3D` + one of those
  scripts, set `prompt_text` / `action_label`, and react to `interacted` in `main.gd` (or
  use `FlavorInteractable` / `ReadableInteractable` with no code at all).

### 4.4 Photography — `scripts/photography/`
**Phase 1 approach (deliberate, documented in `photo_variants.gd`):** the camera does not
ray-trace the world. The room contains four controlled **CapturePoint** areas
(`cp_study`, `cp_portrait`, `cp_clock`, `cp_window`). When the camera is raised the
viewfinder shows which point is in frame (`SUBJECT: …`) or `NO SUBJECT IN FRAME`, and
capturing asks `PhotoVariants.resolve_exposure(point_id, environment_changed)` which
exposure to produce. A capture point can have **variants selected by world state** — the
portrait resolves to `photo_portrait_4` before the room changes and `photo_portrait_3`
after. To upgrade to a real camera, only `CapturePoint.gd` and the signal the player emits
need to change; the library, gallery, journal and puzzles do not know the difference.

- `PhotoLibrary` (autoload): `add_fixed_photo(id)` (prints found in the room),
  `capture(point_id, environment_changed, time_label)` (exposures), `set_record_image`
  (replace an existing exposure when it is re-taken after the room changes), gallery export/import.
- Each `PhotoRecord` carries **unique id, name, description, location, evidence id,
  image path, optional alternate image, capture point, source (print/exposure), discovery
  state, timestamp**.
- Viewfinder (`scripts/ui/viewfinder.gd`): frame corners, rule-of-thirds grid, letterbox,
  frame counter (`EXP n`), `SUBJECT:` label, capture indicator, shutter flash, zoom on RMB
  (FOV 72 → 50 → 30).

### 4.5 Evidence — `scripts/evidence/evidence_manager.gd` + `data/evidence/evidence_catalog.json`
- Structured data, not UI: 14 catalog entries with **id, title, description, type**
  (`document`, `photograph`, `audio`, `contradiction`, `observation`, `deduction`),
  associated photo/document, related evidence IDs.
- Two-step state: an item is first surfaced as **NEW (pending — open to file)**, and becomes
  **FILED** when the player opens it in the journal or marks it read. The journal shows a
  `●` marker and a `· N NEW` count on the tab.
- `surface(id)` / `discover(id)` / `mark_read(id)` / `is_pending(id)` / `is_discovered(id)`,
  plus `export_state()` / `import_state()` for save games.

### 4.6 Investigation journal — `scripts/ui/journal.gd`
- **TAB**, three tabs: `PHOTOGRAPHS`, `DOCUMENTS`, `EVIDENCE`. Auto-rebuilds when the
  library or registry changes.
- Photograph detail: framed image, title, location, description, and the `A ✓ / COMPARE B /
  OPEN` row for marking a pair and jumping to the comparison screen.
- Document detail: full text + `MARK EVIDENCE AS READ [NEW]` shortcut; `OPEN ORIGINAL`
  opens the reader.
- Evidence list: pending (NEW) section, filed section, type tag, related evidence links
  that jump to the related item.

### 4.7 Photograph comparison — `scripts/ui/comparison_screen.gd` + `data/puzzles/*.json`
- Two frames side by side, `CHANGE…` pickers on both sides, `SWAP A ⇄ B`.
- A puzzle (`PuzzleDefinition`) defines: title, prompt, `left_id`/`right_id`,
  `locked_right` (+ hint if the player has no exposure yet), `approval_threshold`, and the
  list of candidate **details** with `id`, `label`, `correct`, and an `inspect` text.
- Flow: tick details → `CONFIRM DEDUCTION` (enabled only once `approval_threshold` details
  are ticked) → each ticked detail is checked against the room:
  - A ticked detail that does **not** differ is **ruled out** (struck through, `NOT PROVEN —
    <detail>`); the screen says the deduction was not accepted and which detail fails, but
    never names the correct answer.
  - Wrong details are eliminated one at a time; a mixed set (one right, one wrong) is
    rejected as a whole and the wrong one is ruled out.
  - The threshold adapts: `min(base, remaining details in play)`, floored at 1, so the
    puzzle can always be finished by elimination — **no dead ends, no random guessing**.
  - Only when *every* ticked detail is correct (and the threshold is met) is the
    deduction confirmed: verdict, evidence surfaced, signal `deduction_confirmed` and
    `puzzle_solved`. The screen stays open (the player reads the verdict and closes it).
- Two puzzles ship: `puzzle_chair` (*The Missing Detail*, the door unlock) and
  `puzzle_portrait` (*The Missing Figure*, the optional second thread). The screen clears
  all per-case state between them.

### 4.8 Scripted environmental change + door unlock — `main.gd`, `study_room.gd`, `portrait_interactable.gd`
- `GameState.set_flag("environment_changed")` emits `environment_changed`.
- `main.gd` applies the change on a short timer (~2.1 s, so the verdict can be read first)
  after the chair deduction: the framed portrait swaps its texture
  `photo_family_before → photo_family_after` (four figures → three) with a brief scale
  shimmer, the door's `unlocked` flag is set, the door shudders, a knock plays, and a
  toast tells the player the wall behind them shifted. The change is a state flag — there
  is no separate cutscene, only the picture itself, its evidence entry and the unlocked door.
- `PortraitInteractable` reacts to the same signal so the change is idempotent and
  survives save / load (`apply_environment_change` / `reset_to_before`).
- All of it is **state-based**: flags live in `GameState`, are serialized to the save
  file, and are re-applied on load.

### 4.9 Save / load
- `ESC → SAVE INVESTIGATION` writes `user://the_last_frame_save.json`: flags, clock, play
  time, player transform, puzzle records, photo gallery, evidence pending/filed, document
  discovery. `LOAD INVESTIGATION` restores all of it and re-syncs the HUD.
- `TITLE → CONTINUE` appears once a save exists.

### 4.10 Audio — `scripts/systems/audio_manager.gd`, `assets/audio/README.md`
- Room ambience and wind loop continuously (two players); one-shots: shutter, four
  footstep variations, paper pickup, paper rattle, door creak, clock tick, knock, photo
  reveal, discovery cue, UI clicks.
- **Every file is original**, synthesised by `tools/asset_sources/make_audio.py` (additive
  sines + filtered noise; no samples, no third-party licences). The audio layer is
  designed to run with Godot's dummy driver (headless CI) — the game does not depend on
  audio to function.

### 4.11 UI — `scripts/ui/`
Dark neutral gray/brown (`GameSettings.COL_*`), off-white / warm cream type, two bundled
OFL fonts (IM Fell English SC for titles, Courier Prime for body; Special Elite is
bundled for the generated paper texture). Everything is legible at 1280×720. Screens:
title, intro card, HUD (corner label, crosshair, prompt pill, toast), viewfinder, reader
(paper sheet for documents, reel transcript for recordings), journal, comparison screen,
pause menu, ending card.

### 4.12 Mode state machine — `scripts/main/main.gd`
`Mode { TITLE, INTRO, PLAY, FOCUS_NOTE, PHOTO, JOURNAL, COMPARE, READER, PAUSE, ENDING }`.
Every transition goes through `_set_mode()`, which refreshes mouse capture, player
controls, input routing and UI visibility in one place. Overlays remember whether they
were opened from `PLAY` or from the `JOURNAL` so closing them returns to the right place.

---

## 5. Folder structure

```
project.godot
scenes/
  main/main.tscn                the only world scene (Main + World + Player + UI nodes)
scripts/
  main/main.gd                  orchestrator / state machine
  player/player.gd              first-person controller
  interaction/                  Interactable + Flavor / Readable / Door / Portrait variants
  photography/                  CapturePoint, PhotoLibrary (autoload), PhotoVariants (data table)
  evidence/evidence_manager.gd  EvidenceManager (autoload)
  documents/document_library.gd DocumentLibrary (autoload)
  puzzles/                      (reserved) — puzzle definitions are data; runtime lives in GameState + comparison_screen
  systems/                      GameState (autoload), AudioManager (autoload), GameSettings (constants/theme helpers)
  data/                         Resource-style record classes: PhotoRecord, EvidenceItem, DocumentRecord, PuzzleDefinition
  environment/                  StudyRoom (procedural room + lighting + interactables), DustMotes
  ui/                           Hud, Crosshair, Viewfinder, FocusMessage, Toast, Journal, ComparisonScreen, Reader, PauseMenu, TitleScreen, EndingScreen, UiTheme
assets/
  textures/                     generated: wood, plaster, rug, curtain, window, notice paper, clock face, dust mote, icon
  photographs/                  6 original graded prints (see CREDITS.md)
  audio/                        16 original WAVs (see README.md in that folder)
  fonts/                        OFL fonts + licence files
  materials/ models/            (reserved / unused in Phase 1 — the room uses code-built meshes)
data/
  photographs/photo_catalog.json   fixed prints, exposures, capture points + variants
  evidence/evidence_catalog.json   14 evidence items
  documents/*.json                 4 documents     recordings/rec_reel4.json  wire recorder transcript
  puzzles/puzzle_chair.json, puzzle_portrait.json
tests/
  e2e_playthrough.gd / .tscn    automated end-to-end playthrough (90 checks + 30 screenshots)
  gd_parse_check.py             gdtoolkit parse check over every .gd
tools/asset_sources/            the Python generators that produced the audio, textures and photo grades
docs/
  TESTING_REPORT.md, KNOWN_LIMITATIONS.md, NEXT_STEPS.md,
  screenshots/ (20 real captures from CI), verification/ (logs of the final green run)
.github/workflows/ci.yml        headless import → parse check → e2e (xvfb + llvmpipe) → boot smoke
ci_out/                         (git-ignored locally; CI publishes its run output here on the branch)
```

Autoloads are used only for systems that must be global and survive `reload_current_scene`
(GameState, EvidenceManager, PhotoLibrary, DocumentLibrary, AudioManager).

---

## 6. Testing — summary (full detail in `docs/TESTING_REPORT.md`)

- **Verified in CI on Godot 4.3** (Linux, Xvfb + Mesa llvmpipe software GL, 1280×720):
  - headless import: OK (no import errors),
  - gdtoolkit parse check: 34 files, 0 parse errors,
  - **end-to-end playthrough: 90 checks, 0 failed**, exit code 0 (`docs/verification/e2e_results.txt`),
  - normal boot smoke (main scene, 240 frames): exit code 0, no script errors.
- The e2e test drives the **real** `main.tscn`: title → intro → movement → collision →
  mouse look → every document / pickup → photography mode → 6 photographs in the gallery
  → journal tabs → evidence filing → comparison (wrong-tick elimination, mixed set,
  rule-outs, threshold shrink, correct deduction) → environmental change → portrait
  texture swap → second compare puzzle → door open → ending → save/load round-trip.
  30 screenshots are written to `ci_out/shots/`; a curated copy is in `docs/screenshots/`.
- A verbatim snapshot of the final run's logs (version, parse check, full e2e transcript
  and results, boot smoke) is kept in `docs/verification/`, and the curated screenshots
  from that same run are in `docs/screenshots/`.
- **Not verified:** Windows hardware, real GPU frame rate, audio *output* (CI has no sound
  card, so the audio driver falls back to a dummy device, and frame rate under llvmpipe is
  not representative). See `docs/KNOWN_LIMITATIONS.md`.

---

## 7. Asset licences

| Asset | Source | Licence |
|---|---|---|
| Audio (all 16 WAVs) | original, synthesised by `tools/asset_sources/make_audio.py` | project-owned, no third-party material |
| Textures (wood, plaster, rug, curtain, window, clock face, notice paper, dust mote) | original, generated by `tools/asset_sources/make_textures.py`, `make_clock.py`, `make_paper.py` | project-owned |
| 3D geometry | none — built in code from Godot primitive meshes (`BoxMesh`, `CylinderMesh`, `QuadMesh`, …) | — |
| Photographs (6 JPGs) | original, AI-generated for this project and graded by `tools/asset_sources/finish_photos.py` (see `assets/photographs/CREDITS.md`) | project-owned |
| IM Fell English SC | Google Fonts / Igino Marini | SIL Open Font License 1.1 (`assets/fonts/OFL-IMFellEnglishSC.txt`) |
| Courier Prime | Quote-Unquote Apps / Alan Dague-Greene | SIL Open Font License 1.1 (`assets/fonts/OFL-CourierPrime.txt`) |
| Special Elite | Astigmatic / Brian J. Bonislawsky | Apache License 2.0 (`assets/fonts/LICENSE-SpecialElite.txt`) |
| Godot Engine | godotengine.org | MIT |

No paid services, no external runtime dependencies, no Unreal features.
