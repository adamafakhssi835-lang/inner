# KNOWN LIMITATIONS — THE LAST FRAME, Chapter 01 "The Assignment" (v0.2.0-chapter01)

Everything listed here is a real, observed limitation of the build as delivered, not a
generic disclaimer. Where a feature is simplified, the working alternative is described,
as are the consequences for the player.

---

## 1. Verification gaps (what has NOT been tested)

| Gap | Why | Consequence |
|---|---|---|
| **No run on Windows** | Development happened in a Linux sandbox / CI; no Windows machine was available | The project uses portable Godot 4.3 APIs and no OS-specific code, but "opens on Windows" is an expectation, not a verified fact. |
| **No packaged build has ever been produced** | `export_presets.cfg` does not exist and no Godot export templates are available in this environment | There is **no Windows (or any) executable** yet. All testing runs the project from source in CI. Creating and boot-testing an export is the next delivery step. |
| **Audio content is unchanged** | Phase 2.5.5 built the mixer, room profiles and rare events, but added **no new recordings** | Sound design depth (material-specific footsteps, door handling, structure creaks) needs recorded assets; the current soundscape is the original 21 files re-routed. |
| **Photography presentation is half-delivered** | The print viewer is in and verified; the camera HUD, post-capture transition, comparison zoom and new camera audio are not | Do not describe the photography system as finished in Phase 2.5.4. See `docs/PHASE25_PLAN.md` §6.3. |
| **Frame times are software-render numbers** | CI runs Mesa llvmpipe under xvfb on a 4-vCPU runner; the game measures 6.8-8.5 FPS there | Those numbers are useful as a regression guard between two builds on the same machine (they showed +8% after the Phase 2.5.2 material change). They say nothing about a real GPU, and the 30 FPS target at 1280x720 remains **unverified**. |
| **No measured frame rate** | The only machine that could run Godot was a GitHub Actions runner with **software rendering (Mesa llvmpipe)** and no GPU | The 30 FPS target on the i5-6300U / integrated graphics is **unverified**. The workload was kept light (five rooms, primitive meshes, only five shadow-casting omnis on a 4096 px atlas and the rest shadowless), but it needs measuring on the real laptop. |
| **No audible audio test** | CI has no sound card; Godot falls back to its dummy audio driver | The 20 WAVs are valid 16-bit PCM mono 22 kHz files, are loaded and played through `AudioManager` without errors, and the e2e run exercises every play call — but nobody has *heard* the mix in this pipeline. Volume balance and loop seams need a human listen. |
| **No manual playthrough by a human** | Only the automated e2e playthrough was run | The automated run touches every system, puzzle, capture point, save/load path and screen, but pacing, difficulty, readability of the on-screen text and "does the mystery land" are design claims a person still has to check. The e2e run takes ~25 s of in-game time. |
| **No exported build** | No export preset is committed and export templates were not installed | Running from the editor / command line is verified; exporting to a Windows `.exe` is a documented step (`README.md` §1) that was not executed here. |

---

## 2. Gameplay / design simplifications (with the working alternative used)

### 2.1 Photography is capture-point based, not a simulated camera
- **Limitation:** pressing the shutter does not analyse the rendered frame. Three invisible
  `CapturePoint` areas (`cp_hall`, `cp_photo_study`, `cp_room17`) are hit by the
  viewfinder's ray; the capture point, the viewing position and world flags decide which
  exposure is produced. Each exposure is a pre-made graded print from
  `assets/photographs/`.
- **Working alternative:** the viewfinder names the subject (`SUBJECT: the hall wall, left
  of the radiator`), refuses a wrong viewing position with `REPOSITION — …` and a toast,
  and hints when a point is still locked (e.g. `cp_room17` needs the `room17_open` flag).
  To upgrade to a real rendered capture, only `capture_point.gd` and the signal the player
  emits need to change; the gallery, journal, evidence and puzzles do not know the
  difference.

### 2.2 Chapter 01 scope
- **Limitation:** only the first floor — 5 areas, 21 evidence items, 3 capture points,
  2 comparison puzzles — is built. The basement, Room 18, later nights and the wider
  household are not in this chapter. The front door is bolted from outside and stays shut.
- **Working alternative:** the chapter ends on a deliberate open note (the completion card
  lists "what the file does not settle"). The `Chapter 01` walkthrough in `README.md` §3
  documents the full intended path.

### 2.3 Contradictions are never resolved for the player
- **Limitation (by design):** comparing the two family portraits files C2 as an *open
  contradiction*. The verdict says explicitly that the pair cannot tell which portrait was
  altered; the game does not accuse anyone and does not change either portrait's
  reliability. **No system ever sets `MANIPULATED` automatically** — only the player's
  hand on the reliability selector can.
- **Consequence:** a player looking for an explicit "solution" to the portrait pair will
  not find one; the deduction route (the hall door, D1) is the one that changes the world.

### 2.4 Room detection is geometric, not trigger-based
- Area membership is computed from the player position against `HouseWorld.AREA_RECTS`
  rectangles rather than Area3D floor triggers. That avoids doorway cross-talk (walking
  through the hall's hidden door briefly reporting the wrong room), at the cost of the
  five room rectangles having to stay aligned with the builders' wall coordinates when
  the layout is edited (the constants are next to each other in `house_world.gd`).

### 2.5 Audio evidence is transcript-only
- Recordings (A1, A2) play their WAV and show the full transcript in the reader; there is
  no recorded voice-over (the project has no TTS, and the WAVs are synthesised tones and
  textures). Every word the recordings "say" is written in `data/recordings/*.json` and
  is visible in the reader and journal.

### 2.6 No texture/3D art pipeline
- All geometry is built procedurally from Godot primitive meshes by `WorldKit` and the
  five area builders; there are no imported 3D models. Textures are generated by
  `tools/asset_sources/make_textures.py` / `make_paper.py` / `make_clock.py`; the 8
  photographs are AI-generated originals graded by `finish_photos*.py`. The look is
  deliberately flat-shaded and readable rather than photoreal.

### 2.7 UI scaling and text
- The UI is laid out for 1280×720 with `canvas_items` stretch; on 4K monitors fonts scale
  up with the canvas (fine), but the reader pages are dense — long documents need
  scrolling. Mouse sensitivity is adjustable; there is no key rebinding and no gamepad
  support.

### 2.8 Save model
- One save slot (`user://last_frame_save.json`, version 2). Loading a completed chapter
  opens the completion card (it does not drop you back into Room 17); `NEW INVESTIGATION`
  from the pause menu or title wipes the current session. There is no autosave: saving is
  an explicit action in the pause menu.

---

## 3. Engine / platform notes

- `Godot 4.3.stable` is the verified engine; newer 4.x versions are untested.
- On exit Godot sometimes prints `resources still in use at exit` on the dummy renderer in
  CI; it does not affect behaviour and does not fail the run.
- No physics jitter or tunnelling observed in the e2e walkthrough (speed ≤ 3.7 m/s,
  capsule collider, `move_and_slide`); `--fixed-fps` is not used in CI.
