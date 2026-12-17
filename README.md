# THE LAST FRAME — Chapter 01: The Assignment

A first-person psychological mystery built in **Godot 4.3 (GDScript, GL Compatibility)**.
Blackwood House is condemned. You are an investigator sent to photograph the first
floor before the survey — one night, five connected rooms, one camera. The rooms and the
photographs do not agree with each other, and the file you were given is already someone
else's.

**Chapter 01: The Assignment** · target playtime for a first-time player: **30–45 minutes**.

| | |
|---|---|
| Engine | Godot 4.3 stable (`config/features = 4.3, GL Compatibility`) |
| Resolution | 1280×720 (canvas_items stretch, keep aspect) |
| Target hardware | Windows PC, i5-6300U / 8 GB / integrated graphics, 30 FPS target |
| Main scene | `res://scenes/main/main.tscn` |
| Version | `0.2.0-chapter01` |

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
No export preset is committed. To export: *Project → Export → Add… → Windows Desktop*,
install the export templates for 4.3, and export. Nothing in the scripts uses `res://`
writing at runtime except `user://last_frame_save.json` (save file),
`user://settings.cfg` (settings) and `res://ci_out/` (test output only).

### Command line
```
godot --path . --rendering-driver opengl3 --resolution 1280x720
```

### Automated verification
The end-to-end test drives the real main scene (see §6):
```
godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/e2e_playthrough.tscn
```
It prints `E2E PASS` / `E2E FAIL` lines, writes screenshots to `ci_out/shots/`, and exits
with code `0` only if every check passed.

---

## 2. Controls

| Input | Action |
|---|---|
| **W A S D** | Move (collision with walls, furniture, closed doors) |
| **Mouse** | Look |
| **Shift** | Walk faster (sprint) |
| **E** | Interact — inspect, read, listen, pick up, advance an observation note |
| **F** | Raise / lower the camera (photography mode) |
| **Left mouse** | Take the photograph (camera raised) |
| **Right mouse** | Lower the camera (leave photography mode) |
| **TAB** | Investigation journal (photographs · documents · audio records · connections · contradictions) |
| **ESC** | Pause menu / close the current overlay |

Shortcuts that work inside overlays: `E` / `SPACE` / `LMB` advance the intro card and
observation notes, `E` / `ESC` / `LMB` close the reader, `ESC` / `TAB` close the journal or
the comparison screen. Mouse sensitivity, master / ambience / effects volumes, fullscreen
and hint display live in **SETTINGS** (title screen and pause menu).

All gameplay inputs are named actions in the `[input]` section of `project.godot`.

---

## 3. Chapter 01 — the five rooms (spoilers)

<details>
<summary>Walkthrough — open only if you want the solution</summary>

The first floor is five connected rooms. You start in the **entrance** with the lights
already on; the front door is bolted from outside and stays shut this chapter.

**A · ENTRANCE** (spawn)
- On the console table: **E001 The Assignment** (letter), **E002 Survey Blueprint**
  (the floor plan; one room carries no name, only its number — 17 — and the surveyor's
  note puts its doorway in the hall's north wall, left of the radiator, "sealed 1974"),
  and the dictaphone cylinder **A1 The Contractor's Message**.
- Everything is read in the reader and filed in the journal; audio records keep a full
  transcript.

**B · MAIN HALL** (through the arch, east)
- On the side table by the south window: the silver print **E003 The Hallway, 12 November
  1974** — a panelled door left of the radiator, ajar, with a brass plate reading 17.
- On the north wall, left of the radiator: papered-over wall with a lighter patch, a
  seam, scratched tally marks and **17** cut into the board — observation **O1**.
- Raise the camera (`F`). The viewfinder names the subject *the hall wall, left of the
  radiator* when the wall is framed from the entrance end of the hall; if you stand too
  close it says `REPOSITION — …`. Take the exposure (LMB): **E004 The First Impossible
  Frame** — your photograph shows a **shut door** where the hall has only wallpaper.
- Open the journal → **PHOTOGRAPHS**, mark the 1974 print as `A` and your exposure as `B`,
  → `OPEN`. In the comparison tick **"The door left of the radiator"** and confirm.
  The other candidate details are ruled out with a verdict; the
  door detail is accepted and the deduction **D1** is filed. After the verdict closes the
  paper seam splits, the latch lets go, and the hidden door swings open into Room 17.

**C · PHOTOGRAPHY STUDY** (through the hall's east doorway)
- On the desk: the field camera, the **N1 Operating Card** (camera tutorial) and the
  **N2 Photography Note**.
- The desk is a capture point (optional): *the study desk*, photographed from the middle
  of the room → **Exposure — The Photography Study** (evidence **P3**).
- The note on the wall carries a pencilled lie about a "damaged negative"; the plate
  boxes on the shelves are labelled with the archive's last assignment.

**D · FAMILY ROOM** (hall's north doorway, right-hand door)
- Two framed portraits on the north wall, side by side:
  - **E005 Family Portrait — Four Figures** (left, gilt frame): Edwin, Margaret, Evelyn —
    and a housekeeper in grey in the open doorway. Examining it adds it to the gallery and
    reveals a folded note tucked behind the frame's lower corner.
  - **E006 Family Portrait — Three Figures** (right): the same room and family, the
    doorway empty.
- Take the folded note (**E007 Note Behind the Portrait**).
- Journal → **PHOTOGRAPHS**: compare the two portraits (`A` = four figures, `B` = three).
  Tick **"The number of people"** and confirm. The verdict is **CONTRADICTION RECORDED**:
  the file records that the pair disagrees, states that neither portrait is willing to be
  the false one, and says outright that it cannot tell which was altered. The contradiction
  **C2** is filed under **CONTRADICTIONS** and stays **UNRESOLVED**; nothing in the room
  changes and no culprit is named.

**E · ROOM 17** (through the door the deduction opened)
- On the workbench, the archive box marked `COLE, ADRIAN — ASSIGNMENT` (**O2**), the
  buff folder **E008 Adrian Cole — Assignment File** ("He always trusts what he sees."),
  the 1974 studio print **P1 Room 17 — The Studio, 1974** (the plate camera aimed at the
  chair, the door shut), and the spool recorder **A2 Spool Recording — Unlabelled**
  ("You were expected, Mr. Cole.").
- The plate camera on its tripod faces the doorway — turned from the way the 1974 print
  records it. Photograph it from the doorway (capture point *the plate camera*) for
  **Exposure — Room 17, Tonight** — evidence **P2** with contradiction **C3** ("the camera has been turned").
- With **both** the file and the recording examined, the plate camera's prompt changes to
  **"Take the last frame"**. `E` closes the file and shows the **Chapter 01 complete**
  card — including what the file does *not* settle.

**Journal notes for the player**
- Five tabs: **PHOTOGRAPHS · DOCUMENTS · AUDIO RECORDS · CONNECTIONS · CONTRADICTIONS**.
- Every evidence record shows its code (E001 …, A1 …), name, description, type, discovery
  state (`NEW — not yet filed` / `FILED`) and its reliability: **VERIFIED · CONTRADICTED ·
  UNRESOLVED · MANIPULATED**. Reliability is the player's judgement, changed by hand on the
  record; **the game never assigns MANIPULATED automatically**, and a contradiction alone
  never marks either side false.
- `NEW` items are filed by opening them and pressing **MARK AS READ · FILE EVIDENCE**.

**Pause and save**
- `ESC` → `SAVE INVESTIGATION` / `LOAD INVESTIGATION` / `SETTINGS` / `CONTROLS` /
  `NEW INVESTIGATION` / `QUIT TO DESKTOP`. The title screen shows **CONTINUE** with the
  saved time, play time and room. Loading a save that ended the chapter returns to the
  completion card.

</details>

---

## 4. Systems

### 4.1 Architecture at a glance

```
autoloads (global, survive scene reloads)
  GameState        areas, flags, puzzles, play time, save / load, chapter completion
  EvidenceManager  the evidence catalog, pending vs filed, reliability
  PhotoLibrary     gallery: archive prints + exposures, capture-point slots
  DocumentLibrary  readable documents + audio recordings (transcripts), discovery state
  AudioManager     one-shot SFX pool + looping ambience + wind, volumes from settings

scenes/main/main.tscn  (the only world scene; everything else is built from it)
  Main (scripts/main/main.gd)          mode state machine + routing
    World (HouseWorld, scripts/environment/house_world.gd)
                                         shell + five area builders + lights + capture points
    Player (CharacterBody3D, scripts/player/player.gd)     controller, interact ray, capture ray
    UI (CanvasLayer with all scripted UI nodes)
```

The house is built procedurally from primitives by `WorldKit` and five builders in
`scripts/environment/areas/` (entrance, hall, study, family, room17). There is no external
3D asset in the project. The single `.tscn` wires the node tree; the UI screens construct
their own controls in `_ready()`.

### 4.2 Chapter 01 layout (constants in the builders / `HouseWorld.AREA_RECTS`)

| Area | x range | z range | Story content |
|---|---|---|---|
| Entrance | -9.0 … -6.6 | -0.9 … 2.3 | E001, E002, A1 |
| Main Hall | -6.6 … 2.4 | -0.9 … 2.3 | E003, O1, hidden door, capture `cp_hall` → E004/C1 |
| Photography Study | 2.4 … 6.4 | -1.4 … 1.9 | N1, N2, capture `cp_photo_study` → P3 |
| Family Room | -3.0 … 1.2 | -4.4 … -0.9 | E005, E006, E007, portraits puzzle → C2 |
| Room 17 | -6.4 … -3.0 | -4.4 … -0.9 | O2, E008, P1, A2, plate camera, capture `cp_room17` → P2/C3 |

Spawn: (-7.9, 0.05, 1.45), facing east into the hall. The current room is derived from
the player's position against `AREA_RECTS` (`HouseWorld.get_area_at`), so a doorway never
reports the room on the far side of the wall. `GameState.set_area()` records
`visited_<area>` flags and the HUD corner line.

### 4.3 Player — `scripts/player/player.gd`
- `CharacterBody3D` with a capsule, gravity, walk 2.4 m/s, sprint 3.7 m/s, mouse look with
  pitch clamp, head-bob and footsteps.
- Two `RayCast3D`s on the camera head:
  - **InteractRay** (2.4 m, mask `world | interactable`) → `get_focus()` returns the
    `Interactable` under the crosshair; the player emits `focus_changed` and
    `interact_requested`. **The player knows nothing about specific objects.**
  - **CaptureRay** (8.5 m, mask `world | capture_point`) → while the camera is raised it
    reports the `CapturePoint` in frame via `capture_focus_changed(point_id)`.
- Raising the camera (`F`) blinds the capture ray for 3 physics frames so holding F into a
  capture never fires an exposure on the same frame. FOV 72 → 50 while raised.
- `teleport(pos, yaw, pitch)` and `look_at_point(pos)` exist for tests.
- Signals: `focus_changed(target)`, `interact_requested(target)`, `capture_focus_changed(point_id)`.

### 4.4 Interaction — `scripts/interaction/`
- `Interactable` (Area3D, layer 2): `prompt_text`, `action_label`, `enabled`,
  `hide_after_use`, `disabled_message`, `interact(by)` → emits `interacted(by)`; subclasses
  override `_on_interact`.
- Variants:
  - `FlavorInteractable` (observation note; optional `alt_text`/`alt_flag`, optional
    `photo_id` that adds a framed picture to the gallery, optional `on_inspect_flag` that
    sets a world flag — e.g. the four-figure portrait reveals the note behind the frame),
  - `ReadableInteractable` (`kind` = `document` | `recording` | `photo`; opens the reader
    or adds the photo to the gallery; `hide_on_take` removes the prop),
  - `WallDoor` (the papered-over doorway: `split_open()` breaks the seam and swings the
    leaf into Room 17 with a latch + door creak; `open_instantly()` restores a save),
  - `ChapterEndInteractable` (the plate camera: `is_ready` once `ev_adrian_file` and
    `ev_final_audio` have been examined; prompt changes to "Take the last frame").

### 4.5 Photography — `scripts/photography/` + `data/photographs/photo_catalog.json`
**Approach (deliberate, documented in `photo_variants.gd`):** the camera does not ray-trace
the world. Each room with a photographable subject holds a **CapturePoint** (Area3D on
physics layer 4 = layer value 8) with a unique `point_id`, a `label`, and a catalog entry
declaring:

| Field | Meaning |
|---|---|
| `id` | unique capture point id (`cp_hall`, `cp_photo_study`, `cp_room17`) |
| `required_position`, `required_radius` | the viewing position on the floor (x, z) and how close to it the player must stand |
| `position_hint` | what the viewfinder says when the point is framed from the wrong place |
| `unlock_flag` | optional world flag that must be set (e.g. `room17_open`) |
| `variants` → `photo_id` | which exposure record the point resolves to (checked in order; `when: always` today) |

Each exposure carries **unique id, name, description, location, evidence id, image path,
source (`archive`/`capture`), capture point id**. The viewfinder shows the subject label
when the exposure is possible, `REPOSITION — …` when the point is framed from the wrong
viewing position, and a hint when the point is still locked; capturing from the wrong
position is refused with the hint as a toast.

- `PhotoLibrary` (autoload): `add_fixed_photo(id)` (prints found in the house),
  `capture(point_id, time_label)` (exposures; re-shooting a point updates its gallery slot
  and never duplicates the record), `has_photo`, `has_point_capture`, `get_point_capture`,
  `is_point_unlocked`, `is_position_valid`, `count`, `capture_count`, export/import/reset.
  **Evidence is registered once, by the capture path in `main.gd` — never inside
  `PhotoLibrary.capture()`** (the library itself never touches `EvidenceManager`).
- To upgrade to a real rendered capture, only `CapturePoint.gd` and the signal the player
  emits need to change; the library, gallery, journal and puzzles do not know the
  difference.

### 4.6 Evidence — `scripts/evidence/evidence_manager.gd` + `data/evidence/evidence_catalog.json`
- 21 catalog entries with **id, code (E001–E008, A1/A2, N1/N2, P1–P3, O1/O2, C1–C3, D1),
  title, description, type** (`document`, `photograph`, `audio`, `observation`,
  `deduction`, `contradiction`), source kind/id, related evidence IDs, default reliability.
- Two-step discovery: an item is first surfaced as **NEW (pending — open to file)**, and
  becomes **FILED** when the player opens / marks it read in the journal.
- **Reliability**: every record carries `verified | contradicted | unresolved | manipulated`
  (`EvidenceItem.RELIABILITIES`). The catalog sets a default; the player changes it by hand
  on the record. `MANIPULATED` is never set automatically by any system — only an explicit
  `set_reliability(id, "manipulated")` from the journal can do it. A contradiction record
  is filed **unresolved** and does not change the reliability of either side.
- API: `surface(id)` / `discover(id)` / `mark_read(id)` / `is_pending(id)` /
  `is_discovered(id)` / `get_reliability(id)` / `set_reliability(id, rel)` /
  `get_all_items()` / `pending_count()` / `export_state()` / `import_state()` / `reset()`.
  Signals: `evidence_changed`, `evidence_discovered(item, is_new)`.

### 4.7 Investigation journal — `scripts/ui/journal.gd`
Five tabs, rebuilt live from the autoloads whenever data changes:
- **PHOTOGRAPHS** — gallery of archive prints and the player's exposures (thumbnail, title,
  location, time taken, description, evidence link). Mark any two as `A` / `B` and press
  `OPEN →` to compare them; `CHANGE…` on the comparison screen can swap either side.
- **DOCUMENTS** — every document the player has read, full text, `VIEW ORIGINAL`, and the
  `MARK EVIDENCE AS READ [NEW]` shortcut while its evidence is still pending.
- **AUDIO RECORDS** — every recording the player has listened to, full transcript,
  `LISTEN AGAIN`, same filing shortcut.
- **CONNECTIONS** — every non-contradiction evidence record: `NEW — OPEN TO FILE` and
  `ON FILE` sections; each row shows the code, type tag and current reliability.
- **CONTRADICTIONS** — every `contradiction` record (C1, C2, C3). Records of disagreement
  are kept here as **open contradictions** — recorded, never resolved for the player.
- Evidence detail: code, type, state, title, description, the **reliability selector**
  (VERIFIED / CONTRADICTED / UNRESOLVED / MANIPULATED; click to set by hand), the
  "the house never marks a record MANIPULATED for you" note, related records (click to
  jump), `MARK AS READ · FILE EVIDENCE` while pending, and `VIEW IN PHOTOGRAPHS` /
  `VIEW ORIGINAL` links.

### 4.8 Photograph comparison — `scripts/ui/comparison_screen.gd` + `data/puzzles/*.json`
- Two frames side by side (`A` reference / `B` comparison), `CHANGE…` pickers, `SWAP A ⇄ B`.
- A puzzle (`PuzzleDefinition`) defines: id, title, prompt, `left_id`/`right_id`,
  `locked_right` + `right_locked_hint`, `approval_threshold`, and the candidate details
  with `id`, `label`, `hint` (neutral pointer), `correct`, `verdict`, optional
  `evidence_id` and `reaction`.
- Flow: tick details → `CONFIRM DEDUCTION` (enabled once `approval_threshold` details are
  ticked; the threshold shrinks to the number of details still in play, floored at 1).
  - A wrongly ticked detail is ruled out (`NOT PROVEN — <detail>` + its verdict); a mixed
    set is rejected as a whole and only the wrong detail(s) are ruled out.
  - When `locked_right` is set and the player has no exposure of that side yet, the
    analysis column shows **MISSING EXPOSURE + the hint** instead of the details.
  - **`puzzle_missing_door`** (1974 print vs tonight's hall exposure): the correct detail
    `door_ajars` files D1 and its reaction — the paper seam splits and the hidden door
    opens into Room 17. The screen reports `DEDUCTION CONFIRMED`.
  - **`puzzle_portraits`** (four figures vs three): the correct detail `people_count` files
    C2. The screen reports **`CONTRADICTION RECORDED`** — the verdict says explicitly that
    the pair cannot tell which portrait was altered, nothing in the world changes, and no
    character is accused. `locked_right` is false (both portraits are prints in the room).
- The screen clears all per-case state between pairs and shows no case file for a pair
  that has none (any two photographs can still be laid side by side and studied).

### 4.9 Audio — `scripts/systems/audio_manager.gd`, `assets/audio/README.md`
- Room ambience and wind loop continuously; one-shots: shutter, capture cue, four footstep
  variations, paper pickup, paper rattle, recorder click, latch, door creak, whisper swell,
  photo reveal, discovery cue, UI clicks. Volumes follow the settings screen.
- **Every file is original**, synthesised by `tools/asset_sources/make_audio.py` (additive
  sines + filtered noise; no samples, no third-party licences). CI has no sound card, so
  the audio layer runs on Godot's dummy driver there; the game does not depend on audio to
  function.

### 4.10 UI — `scripts/ui/`
Dark neutral gray/brown (`GameSettings.COL_*`), off-white / warm cream type, bundled OFL
fonts (IM Fell English SC for titles, Courier Prime for body, Special Elite for paper).
Screens: title (NEW GAME / CONTINUE + save summary / SETTINGS / QUIT), settings, intro
card, HUD (corner line, crosshair, prompt pill, toast), viewfinder, reader (paper sheet or
blueprint sheet for documents; transcript for recordings), journal, comparison screen,
pause menu (RESUME / SAVE / LOAD / NEW / CONTROLS / SETTINGS / QUIT), chapter-complete card
(run statistics + what the file does not settle + PLAY AGAIN / QUIT).

### 4.11 Mode state machine — `scripts/main/main.gd`
`Mode { TITLE, INTRO, PLAY, FOCUS_NOTE, PHOTO, JOURNAL, COMPARE, READER, PAUSE, SETTINGS, ENDING }`.
Every transition goes through `_set_mode()` / `_refresh_input_and_ui()`, which refreshes
mouse capture, player controls, input routing and UI visibility in one place. Overlays
remember whether they were opened from `PLAY`, the `JOURNAL`, the title or the pause menu
so closing them returns to the right place. The chapter-complete card is the `ENDING`
state. `Main` keeps processing while the tree is paused.

### 4.12 Save / load and settings
- `user://last_frame_save.json` (save version 2): version, saved_at, play time, flags,
  current area, puzzle solved/attempts, evidence (discovered / pending / reliability),
  photo gallery (order, records, capture-point slots), document + recording discovery,
  player transform, world state. `ESC → SAVE INVESTIGATION` writes it;
  `TITLE → CONTINUE` and `ESC → LOAD INVESTIGATION` restore it (`GameState.apply_save`
  then re-applies world state: hidden door, revealed note, plate camera readiness).
- `user://settings.cfg`: mouse sensitivity, master / ambience / effects volumes,
  fullscreen, interaction hints. Written on every change in the settings screen, applied
  immediately (audio buses, player sensitivity, window mode) and again at boot.

---

## 5. Folder structure

```
project.godot                    autoloads, input map, layers (world / interactable / trigger / capture_point)
scenes/
  main/main.tscn                 the only world scene (Main + World + Player + UI nodes)
scripts/
  main/main.gd                   orchestrator / state machine
  player/player.gd               first-person controller
  interaction/                   Interactable + Flavor / Readable / WallDoor / ChapterEnd
  photography/                   CapturePoint, PhotoLibrary (autoload), PhotoVariants (catalog reader)
  evidence/evidence_manager.gd   EvidenceManager (autoload)
  documents/document_library.gd  DocumentLibrary (autoload)
  systems/                       GameState (autoload), AudioManager (autoload), GameSettings (consts, theme, settings, saves)
  data/                          record classes: EvidenceItem, DocumentRecord, PhotoRecord, PuzzleDefinition
  environment/                   WorldKit, HouseWorld + areas/entrance|hall|study|family|room17_builder.gd
  ui/                            Hud, Crosshair, Viewfinder, FocusMessage, Toast, Journal, ComparisonScreen,
                                 Reader, PauseMenu, TitleScreen, SettingsScreen, ChapterCompleteScreen, UiTheme
assets/
  textures/                      generated: wood, plaster, rug, curtain, exterior, clock face, blueprint, chalk marks, room plates
  photographs/                   8 original graded prints (see CREDITS.md)
  audio/                        20 original WAVs (see README.md in that folder)
  fonts/                        OFL/Apache fonts + licence files
data/
  evidence/evidence_catalog.json    21 evidence items
  photographs/photo_catalog.json    4 fixed prints, 3 capture points, 3 exposures
  documents/*.json                  6 documents      recordings/*.json  2 audio recordings
  puzzles/puzzle_missing_door.json, puzzle_portraits.json
tests/
  e2e_playthrough.gd / .tscn    automated end-to-end playthrough (190 checks + 27 screenshots)
  gd_parse_check.py             gdtoolkit parse check over every .gd
tools/asset_sources/            the Python generators that produced the audio, textures and photo grades
docs/
  TESTING_REPORT.md, KNOWN_LIMITATIONS.md, NEXT_STEPS.md,
  screenshots/ (curated captures from CI), verification/ (logs of the final green run)
.github/workflows/ci.yml        headless import → parse check → e2e (xvfb + llvmpipe) → boot smoke
ci_out/                         (git-ignored locally; CI publishes its run output here on the branch)
```

Autoloads are used only for systems that must be global and survive `reload_current_scene`
(GameState, EvidenceManager, PhotoLibrary, DocumentLibrary, AudioManager).

---

## 6. Testing — summary (full detail in `docs/TESTING_REPORT.md`)

- **Verified in CI on Godot 4.3** (Linux, Xvfb + Mesa llvmpipe software GL, 1280×720):
  - headless import: OK (no import errors),
  - gdtoolkit parse check: 40 files, 0 parse errors,
  - **end-to-end playthrough: 190 checks, 0 failed**, exit code 0
    (`docs/verification/e2e_results.txt`),
  - normal boot smoke (main scene, 240 frames): exit code 0, no script errors.
- The e2e test drives the **real** `main.tscn`: title → settings (persist + apply) →
  new game → intro → movement / collision / mouse look → E001, E002, A1 → journal five
  tabs + reliability (nothing auto-manipulated, explicit manipulates by hand) → hall:
  E003, O1, capture point hit, wrong-position refusal, correct capture E004, re-shoot
  without duplication, RMB lowers the camera → comparison: locked-right hint, wrong
  detail ruled out, D1 confirmed → hidden door splits on the timer → walk through into
  Room 17 and back out → study: N1, N2, P3 exposure → family room: E005 + note reveal,
  E007, E006, portraits comparison → `CONTRADICTION RECORDED`, contradiction tab lists
  C1 + C2, no reliability auto-set → Room 17: O2, P1, plate camera not-ready, E008, A2,
  ready → P2 exposure → chapter completion card → save / load round-trip (puzzles,
  gallery, documents, recordings, flags, evidence, reliability, play time, ending card) →
  fresh-launch CONTINUE (picked-up props stay taken) → restart → door-split window save →
  pause menu (HUD keeps processing while paused; LOAD refreshes after SAVE), settings
  from pause, resume. Regression checks also cover the journal's VIEW ORIGINAL returning
  to the journal, a standing comparison verdict surviving re-inspection, and the solved
  comparison's filed state ([E] reads it back), and the settings "Interaction hints" toggle
gating the comparison nudge.
  27 screenshots are written to `ci_out/shots/`; a curated copy is in `docs/screenshots/`.
- A verbatim snapshot of the final run's logs is kept in `docs/verification/`, and the
  curated screenshots from that same run are in `docs/screenshots/`.
- **Not verified:** Windows hardware, real GPU frame rate, audio *output* (CI has no sound
  card, so the audio driver falls back to a dummy device, and frame rate under llvmpipe is
  not representative), and human playtesting for pacing / difficulty. See
  `docs/KNOWN_LIMITATIONS.md`.

---

## 7. Asset licences

| Asset | Source | Licence |
|---|---|---|
| Audio (all 20 WAVs) | original, synthesised by `tools/asset_sources/make_audio.py` | project-owned, no third-party material |
| Textures (wood, plaster, rug, curtain, exterior, clock face, blueprint, chalk marks, room plates) | original, generated by `tools/asset_sources/make_textures.py`, `make_paper.py` | project-owned |
| 3D geometry | none — built in code from Godot primitive meshes (`BoxMesh`, `CylinderMesh`, `QuadMesh`, …) | — |
| Photographs (8 JPGs) | original, AI-generated for this project and graded by `tools/asset_sources/finish_photos.py` and `finish_photos_ch1.py` (see `assets/photographs/CREDITS.md`) | project-owned |
| IM Fell English SC | Google Fonts / Igino Marini | SIL Open Font License 1.1 (`assets/fonts/OFL-IMFellEnglishSC.txt`) |
| Courier Prime | Quote-Unquote Apps / Alan Dague-Greene | SIL Open Font License 1.1 (`assets/fonts/OFL-CourierPrime.txt`) |
| Special Elite | Astigmatic / Brian J. Bonislawsky | Apache License 2.0 (`assets/fonts/LICENSE-SpecialElite.txt`) |
| Godot Engine | godotengine.org | MIT |

No paid services, no external runtime dependencies.
