# KNOWN LIMITATIONS — THE LAST FRAME, Phase 1

Everything listed here is a real, observed limitation of the prototype as delivered, not a
generic disclaimer. Where a feature is simplified, the working alternative that was chosen
is described, as are the consequences for the player.

---

## 1. Verification gaps (what has NOT been tested)

| Gap | Why | Consequence |
|---|---|---|
| **No run on Windows** | Development happened in a Linux sandbox/CI; no Windows machine was available | The project uses portable Godot 4.3 APIs and no OS-specific code, but "opens on Windows" is an expectation, not a verified fact. First thing to do on a Windows machine: open the project in Godot 4.3 and run it. |
| **No measured frame rate** | The only machine that could run Godot was a GitHub Actions runner with **software rendering (Mesa llvmpipe)** and no GPU | The 30 FPS target on the i5-6300U / integrated graphics is **unverified**. The workload was kept deliberately light (see §4), but it needs measuring on the real laptop. |
| **No audible audio test** | CI has no sound card; Godot falls back to its dummy audio driver | The WAVs are valid 16-bit PCM mono 22 kHz files, they are loaded and played through `AudioManager` without errors, and the e2e run exercises every play call — but nobody has *heard* the mix in this pipeline. Volume balance and loop seams need a human listen. |
| **No manual playthrough by a human** | Only the automated e2e playthrough was run | The automated run goes through every system, but "10–15 minutes and feels fair" is a design claim that needs a real player. The e2e run itself takes ~22 s of in-game time. |
| **No exported build** | No export preset is committed and export templates were not installed | Running from the editor / command line is verified; exporting to a Windows `.exe` is a documented step (`README.md` §1) that was not executed here. |

---

## 2. Gameplay / design simplifications (with the working alternative that was used)

### 2.1 Photography is capture-point based, not a simulated camera
- **Limitation:** pressing the shutter does not analyse what is on screen. Four invisible
  `CapturePoint` areas (study corner, framed portrait, wall clock, window) are hit by the
  viewfinder's ray; the capture point (plus world state) decides which exposure is produced.
  Aiming at the desk, the bookshelf or the floor and pressing Space produces
  *"Nothing worth an exposure in frame…"*.
- **Working alternative:** the viewfinder explicitly tells the player which subject is
  framed (`SUBJECT: THE STUDY CORNER`), so the mechanic reads as "frame the subject
  properly" rather than "guess what the game wants". Capture points can select variants
  by world state (the portrait yields a four-figure exposure before the change and a
  three-figure exposure after it).
- **Consequence:** photographs are fixed, authored images — they do not reflect the real
  camera angle, zoom or lighting. There are **6 photograph records** in total (2 prints
  + 4 exposures; the portrait exposure has two variants).
- **Upgrade path:** only `CapturePoint.gd` / the player's `capture_focus_changed` signal
  and `PhotoVariants.resolve_exposure` would need replacing for a real render-to-texture
  camera; the library, gallery, journal, comparison screen and puzzles are independent of
  the capture mechanism.

### 2.2 One room and a short corridor
- Phase 1 is a single room (the study) plus a 2.7 m corridor stub behind the door, built
  procedurally from primitive meshes with generated textures. There is no exterior, no
  other floor of the house, no other character, and no physics props (nothing can be
  picked up and carried or thrown; the chair cannot be moved by the player).
- The corridor is a visual exit only: walking into it triggers the ending card.
- The "window view" is a painted texture on a quad, not a 3D exterior.

### 2.3 Two puzzles, one required
- `puzzle_chair` ("The Missing Detail") is the required puzzle and unlocks the door.
- `puzzle_portrait` ("The Missing Figure") is an optional second thread that completes
  the evidence trail (it needs the changed portrait to be read or re-photographed, then
  compared against the corridor photograph). Missing it does not block the ending.
- The comparison screen shows a fixed set of candidate details per puzzle (5 for the
  chair, 4 for the portrait). "Highlighting differences" is implemented as per-detail
  inspection text and a tick list, **not** as drawn boxes/overlays on the images.
- Wrong details are eliminated one at a time, and the required tick count shrinks to
  whatever is still in play (minimum 1). This guarantees the puzzle can always be solved
  by elimination — the trade-off is that a player who clicks through every option will
  eventually be left with the answer without having understood it. Wrong ticks do not
  penalise or hide anything, and the correct answer is never named before confirmation.

### 2.4 Environmental change is a picture swap (no cutscene, no moved furniture)
- After the chair deduction, the framed family portrait's texture is swapped from four
  figures to three (with a short scale shimmer), the door unlocks, the door shudders and
  knocks. The room geometry, the chair, the clock and the other props do **not** change.
- The same is true of the photograph: `photo_family_before` and `photo_family_after` are
  two separately generated images that share composition but are not pixel-aligned, so
  the two figures that remain are similar but not identical between the two versions.
- The clock is permanently stopped at 3:17; time of day never advances (the HUD clock is
  a session clock that starts at 21:47 and counts real minutes, not in-game hours).

### 2.5 Audio is short loops and synthesised one-shots
- Ambience and wind are 15–20 s loops; no adaptive mixing beyond start/stop and a wind
  volume setter. Footsteps are timer-driven by distance walked (not surface-accurate).
- All sounds are procedurally synthesised placeholders. They are original and licence-clean
  but deliberately simple (no real recordings, no voice acting for the wire recorder — the
  recorder is presented as a written transcript).

### 2.6 UI / interaction
- UI is built in code at a fixed logical 1280×720 with `canvas_items` stretch and
  `keep` aspect. On non-16:9 displays the game letterboxes. No gamepad support, no key
  rebinding, no localisation (English only), no colour-blind options.
- Mouse sensitivity is a constant in `GameSettings` (`PLAYER_MOUSE_SENSITIVITY = 0.0022`),
  not exposed in a settings menu.
- The journal list is a single scroll column; long evidence lists would need scrolling
  (the first 10 items fit without it; 14 items exist in the catalog).
- Reading a document always opens the full-screen reader first; evidence is only *filed*
  when the player opens it in the journal or presses "MARK EVIDENCE AS READ". Nothing
  auto-files. The journal is therefore usable without opening it, but a player who never
  opens the evidence tab will see "· N NEW" remain.
- Interaction uses one 3 m RayCast3D from the camera; there is no object highlight/outline
  on hover, only the prompt pill and the crosshair colour change.

---

## 3. Technical limitations

- **Single world scene.** `scenes/main/main.tscn` is the only authored `.tscn`; all
  interactables and the room geometry are created at runtime by `study_room.gd`. This
  keeps the project small and reviewable, but it means the room is **not editable in the
  Godot scene editor** — positions and dimensions live in script constants/coordinates.
- **Untyped sections of data flow.** JSON catalogs are parsed into typed record objects
  (`PhotoRecord`, `EvidenceItem`, `DocumentRecord`, `PuzzleDefinition`), but the catalogs
  themselves are plain JSON, not `.tres` Resources, and validation is minimal: a typo in
  an id (e.g. a puzzle referencing a photo that does not exist) is only caught by the e2e
  test, not by the loader. One such mismatch (`photo_portrait_now`) was found and fixed
  during testing.
- **Autoload state holds `RefCounted`/`Resource` objects at exit**, so Godot prints
  `ObjectDB instances leaked at exit` / `N resources still in use at exit` on shutdown.
  This is a shutdown notice, not a runtime error; the boot smoke test exits 0.
- **Warnings-as-errors in project settings?** No, but GDScript warnings are surfaced
  strictly: several inference warnings were treated as errors during development
  (`var x := max(...)` → Variant inference), so typed math (`maxi/mini/clampi/maxf`) is
  used throughout. The code relies on that discipline rather than the parser alone — a
  gdtoolkit parse pass does not catch type errors; only Godot's own load does.
- **Only verified on Godot 4.3.** `project.godot` declares 4.3 features; opening in a
  different 4.x version may re-import assets or show upgrade prompts.
- **Save file** is a single slot in `user://the_last_frame_save.json`; manual save/load
  only (no autosave, no checkpoints mid-puzzle). Loading re-syncs the HUD and the world
  state (portrait texture, door unlocked) but does not restore the exact in-progress
  comparison screen — the player continues from gameplay.
- **Unused folders** `assets/models`, `assets/materials`, `scripts/puzzles`, `screenshots/`
  are placeholders for the folder layout requested in the brief; Phase 1 puts nothing in
  them. `tools/asset_sources/raw_photos/` (15 MB of PNG sources for the six JPGs) is
  generator input, not runtime content, and is excluded from the shipped ZIP.
- **CI-only verification loop.** Since the development sandbox could not execute Godot,
  each iteration cost a CI run (import + parse + e2e + boot, ~2–3 min each). The final
  state is green, but the test suite was written by the same author as the game; it
  drives real inputs (`Input.parse_input_event`) and real scenes, yet it is not an
  independent QA pass.

---

## 4. What was done for performance (unmeasured, designed in)

- GL Compatibility renderer; no MSAA, no screen-space AA; anisotropic filtering off;
  no glow, SSAO, DOF or volumetric fog.
- Lighting = one `DirectionalLight3D` ("window daylight") with a single 1024-px
  **orthographic** shadow map (max distance 9 m, opacity 0.82) plus three `OmniLight3D`s
  with **shadows disabled** (desk lamp, room fill, corridor) and a flat ambient colour.
  The only environment post-effects are filmic tonemapping and a slight saturation/contrast
  adjustment; `Environment.fog` is enabled at a very low density (0.006) for depth tint.
- Room built from a few dozen primitive meshes sharing a small set of materials.
- Dust is a single `MultiMesh` (40 unshaded quads); `DustMotes._process` rewrites 40
  transforms per frame with no allocations.
- 22 kHz mono 16-bit WAVs, 16 files; the whole `assets/` folder is ~3.7 MB.
- Physics: one `CharacterBody3D` capsule, four `CapturePoint` `Area3D`s, and a set of
  non-monitoring `Area3D` interactables that are only queried by the player's raycast.

The only frame-rate observation available is from software rendering on CI and is **not**
a valid performance measurement (see `docs/TESTING_REPORT.md` §5).

## 5. Known rough edges / todo candidates for Phase 2

1. Measure FPS on the target laptop and tune shadow distance / texture sizes if needed.
2. Validate catalog references at load time (puzzle → photo → evidence → document ids) and
   print a clear error, instead of relying on the e2e test.
3. Give the comparison screen real visual difference highlighting (boxes/circles on the
   images) rather than text-only inspection.
4. Move at least the room layout into an editable `.tscn` or a data file so level tweaks
   don't require editing `study_room.gd`.
5. Listen to the audio mix on real hardware; lengthen or crossfade the ambience loops.
6. Add a settings screen (mouse sensitivity, volume, fullscreen) and key rebinding.
7. Make the two family portraits pixel-aligned (same base image, edited figure) so the
   change reads cleanly when flicking between them.
