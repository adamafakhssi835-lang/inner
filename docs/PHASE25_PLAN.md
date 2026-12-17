# PHASE 2.5 — Visual polish & quality pass (Chapter 01)

Working plan, stage log and technical audit for the Phase 2.5 pass on
*THE LAST FRAME — Chapter 01: The Assignment*.

- Base commit: `273e236` (last green 156-check CI run `49909442320`), safety backup branch
  `backup/ch01-pre-phase25` pushed at the same commit.
- Rules for this pass: continue from the Ch01 branch; never restore the Phase-1 prototype
  commits (`2e0b3b2`..`5e967a9`); no Chapter 02 content; no generic horror assets; story
  events, gameplay systems and evidence logic stay exactly as they are; readability is never
  sacrificed; every measurement replaces a claim.
- Engine: **Godot 4.3.stable** (verified in CI: `4.3.stable.official.77dcf97d8`).
- CI is the only renderer available to this pass (Linux, Xvfb, Mesa llvmpipe software GL,
  1280×720). No Windows machine and no Godot binary exist in the development sandbox, so
  "looks right on Windows" is never claimed — it is listed as a verification gap.

## Approved palette (used naturally)

| Name | Hex | RGB (0..1) | Use |
|---|---|---|---|
| Charcoal | `#17191B` | 0.090, 0.098, 0.106 | deepest surfaces, viewfinder bars, scrims |
| Cold Slate | `#343B40` | 0.204, 0.231, 0.251 | cool secondary surfaces, window light, secondary text accents |
| Aged Wood | `#574538` | 0.341, 0.271, 0.220 | furniture, frames, trim, casings |
| Faded Paper | `#C4B99F` | 0.769, 0.725, 0.624 | document sheets, paper props |
| Dusty Ivory | `#DED7C8` | 0.871, 0.843, 0.784 | primary text, labels |
| Muted Burgundy | `#684444` | 0.408, 0.267, 0.267 | warnings, ruled-out marks, wax seals, tape |

Typography intent: serif (IM Fell English SC) for selected headings and archival titles,
sans-serif for UI information (labels, buttons, body copy), typewriter (Special Elite) and
italic letter face (Courier Prime Italic) kept for documents and archival text.

## Stages

Each stage: implement → run parse check + CI e2e → inspect the fresh screenshots → fix
regressions → commit + push → update this log. A critical failure stops the pass.

| # | Stage | Status |
|---|---|---|
| 1 | Technical audit & bug fixes | done — CI run `50067029736`: 162 checks, 0 failed — see §1 |
| 2 | Environment & lighting (materials, five areas, light sources) | done — CI run `50080895287`: 180 checks, 0 failed — see §2 |
| 2b | Audit (Phase 2.5.1) + technical fixes (Phase 2.5.1b) | done — CI run `50129976819`: 190 checks, 0 failed — see §3 |
| 3 | UI & typography (palette, serif/sans split, all screens at 1280×720) | pending |
| 4 | Photography presentation (viewfinder, capture feedback, comparison, photo viewer) | pending |
| 5 | Audio & animation polish | pending |
| 6 | Optimization & final QA | pending |

---

## 1. Stage 1 — technical audit & bug fixes

Audit method: every script under `scripts/` and `tests/` read end to end, all 27 shipped
screenshots inspected at 1280×720, catalogs and assets checked against the code, the last
CI logs (`ci_out/`) read. Findings and disposition:

| # | Finding (evidence) | Disposition |
|---|---|---|
| 1 | **Comparison tick rows clip mid-word** (`16_compare_hall.png`: "The door left of the radi…", "The open doorway at the ri…"). The label button had `clip_text = true` with no ellipsis or wrapping, and collided with the right-aligned TICK column. | Fixed: the detail row is now a wrapping label button (`autowrap_mode = WORD_SMART`) beside a fixed-width tick button aligned to the top of the row; the full label is always readable. e2e asserts the row label is not clipped. |
| 2 | **Viewfinder corner bleed** (`14_*`/`15_*`: the HUD corner line "BLACKWOOD HOUSE · THE MAIN HALL · 20:40" ghosts through the top letterbox behind "LAST FRAME · EXP 2"). | Fixed: the HUD corner line is cleared while the camera is raised. e2e asserts the corner label is empty in photo mode. |
| 3 | **Title footer runs off the right edge** (`01_title.png`: controls line ends at "· RMB lower camera ·" and is cut). | Fixed: the footer is a two-line block (build line + autowrapped controls line). e2e asserts the controls label fits inside the 1280 px viewport. |
| 4 | **Plate camera "not ready" note is wrong when only one record is missing** (`main.gd _interact_chapter_end` always adds "There is a folder missing from your file, and a voice you have not heard to the end."). | Fixed: `ChapterEndInteractable.missing_lines()` lists exactly what is still missing (folder, recording, or both). e2e asserts the note names the recording after the file has been read. |
| 5 | **Dead `Toast` screen** (`scripts/ui/toast.gd` + `UI/Toast` node + `main.gd: toast`): never shown; the HUD's own toast is the one in use. | Removed (script, scene node, ext_resource, variable). |
| 6 | **`AudioManager.play_step()` ignores the Effects volume setting** and `set_wind_level()` double-applies the ambience multiplier (stores an already-scaled value as the base). | Fixed: footsteps scale with `sfx_volume`; `set_wind_level()` stores the true base level. |
| 7 | `main.gd _on_reader_closed` sets `mode = Mode.JOURNAL` twice and then calls `_set_mode`. | Tidied (single `_set_mode`). |
| 8 | `docs/KNOWN_LIMITATIONS.md` §1 says "unshadowed-free point/omni lights". | Corrected. |
| 9 | `DustMotes` script exists but no builder instantiates it (it was only in `tool/`-side scratch; the first rendered inspection at the end of Stage 1 shows the surfaces are noise-blobby and flat). | Stage 2. |
| 10 | `assets/audio/knock.wav` and `clock_tick.wav` are shipped but never played. | Kept for Stage 5 (purposeful cues: mantel clock in the family room, knock at the front door). |

Not defects (checked and confirmed correct): `FlavorInteractable.alt_text/alt_flag` are
implemented and documented (unused by Chapter 01 content); `GameState` save v2 round-trip;
the hidden-door split window; pause/HUD `process_mode`; the door/portrait evidence
plumbing.

---

## 2. Stage 2 — environment & lighting

Every decision below was checked against the **Godot 4.3-stable** sources
(`drivers/gles3/`, `scene/resources/environment.cpp`, `scene/3d/light_3d.cpp`), then
asserted in the e2e run rather than assumed.

### 2.1 The window bug (root cause of the black study window, `20_study.png`)

Each area builder built its own sash window inline. Two of them put the *exterior*
quad and the *glass* quad at a rotation that pointed away from the room, so with
back-face culling the window rendered as a black hole — the study window in
`20_study.png` is entirely black, and the hall/study glass was invisible from inside.
The entrance window had no glass quad at all.

Fix: one shared `WorldKit.window()` builder (frame, mullions, sill, exterior, glass,
optional curtains/rod, optional light shaft + dust), with every quad oriented **into
the room**. The four builders now call it instead of duplicating ~25 lines each, and
the entrance window gained its missing pane. e2e asserts, per window, that the
exterior and glass normals dot the room direction > 0.5.

### 2.2 Shadows

The house had 19 omnis, none casting shadows: geometry floated, walls met with no
contact darkening, and the only depth cue was light falloff. Shadowing every light
would cost hundreds of megabytes of atlas, so:

- `project.godot`: positional shadow atlas **2048 px** with quadrants **1 / 1 / 2 / 2**.
  The subdiv value is the enum index ("Disabled, 1 Shadow, 4 Shadows, 16, 64, 256,
  1024"), and GLES3 packs one cube shadow per slot with the six faces inside it
  (`shadow_size = shadow_size / 2` per face in `rasterizer_scene_gles3.cpp`). At 2048
  that is **2 slots @ 1024 px (512 px per face) + 8 slots @ 512 px (256 px per face)** —
  ten slots for five lights. Atlas size only sets VRAM: the per-frame shadow cost comes
  from the slot size, so 2048 buys the same picture as the 4096 default for a quarter of
  the memory (16 MB at 16 bits, friendly to the target i5/iGPU). No 8192 attempt (134 MB).
- `shadows = true` on five hero lights only: `EntTableLight`, `HallPendantLight`,
  `StudyDeskLight`, `FamPortraitWallLight`, `R17BulbLight` (`w.room17_light`). The
  remaining 14 stay shadowless. e2e asserts the casting set is exactly those five.
- Bias: GLES3 adds the omni `shadow_bias` **raw in metres** to the shadow-pass depth
  (`scene.glsl:1885`), and `OmniLight3D`'s own default is `0.03`. The kit now takes
  `shadow_bias = 0.05` (slightly above default, safe at 512–1024 px faces) and leaves
  `shadow_normal_bias` at 1.0.

### 2.3 Light shafts and dust motes

`dust_motes.gd` existed but nothing instantiated it. Windows now throw a fake
volumetric shaft and the motes live inside it:

- New texture `light_shaft.png` (128×256 RGBA, generated deterministically by
  `make_textures.py::make_shaft`): bright at the window end, fading along the length and
  at the side edges, with a little noise so it is not a flat gradient. Additive,
  unshaded, double-sided, `cast_shadow = OFF`. The quad is angled from the window down
  into the room and its local **+Y points back at the window** (texture v = 1 at the
  bright end).
- `dust_mote.png` regenerated (32×32 RGBA radial dot) — it had been deleted in the
  Phase-1 commit `4127ef5`.
- Motes: one `MultiMesh` per window (46 instances, `SphereMesh` r = 1 cm, additive
  unshaded material), seeded so the scattering is identical every run, drifting
  sub-millimetre. `DustMotes._process` now updates at ~15 Hz instead of every frame —
  230 instances rebuilt per frame in GDScript was wasted CPU in a software-GL run.
- Room 17 has no window (sealed studio), so it gets the same treatment from its
  doorway: a faint shaft of hall light spilling through the open hidden door.

### 2.4 Environment and post

Verified in `environment.cpp` / `post.glsl` / the GLES3 glow shader:

- Glow: **screen blend** (`Environment`'s default is softlight), `intensity 0.45`,
  `strength 1.1`, `hdr_threshold 0.75`, `hdr_scale 0.25`, `normalized`. The
  Compatibility renderer here renders LDR (RT format `GL_RGB10_A2`, not `hdr_2d`), so
  the threshold sees tonemapped values — 0.75 catches the emissive shades and the bare
  bulb without smearing walls.
- Fog: **depth mode** (explicitly set — the Godot default is *exponential*, which would
  ignore begin/end/curve), `begin 4.5`, `end 15.0`, `curve 1.6`, `density 0.30`, colour
  near-black. GLES3 computes
  `fog_amount = pow(smoothstep(begin, end, dist), curve) * density` (`scene.glsl:1312`).
- Tonemap: FILMIC kept, exposure raised `1.06 → 1.12`, white 1.15; adjustments
  saturation 0.86 / contrast 1.04 unchanged.
- Floor roughness `0.95 → 0.72` so the window light draws a specular streak on the
  boards instead of a dead matte slab.

### 2.5 Material cache bug

`WorldKit.mat()` and `flat()` keyed their caches on name/uv/tint/emission but **not**
roughness, so two same-named materials with different roughness silently returned the
first one. Both keys now include `rough`.

### 2.6 Verification (Stage 2)

New e2e assertions (all in `tests/e2e_playthrough.gd`):

1. screen-blended glow enabled, depth fog with `end > begin`, FILMIC exposure ≥ 1.10;
2. project shadow atlas reads back as 2048 px with quadrants `[1, 1, 2, 2]`;
3. exactly the five hero omnis have `shadow_enabled`;
4. per window (×5): exterior/glass normals face into the room, glass present except at
   the entrance;
5. every window has a light shaft with a non-degenerate basis, ≥ 200 motes total;
6. the motes actually move between frames.

### 2.7 What the rendered frames changed

Stage 2 took four CI runs, because design intent and pixels disagree. Each round was
judged on the fresh `docs/screenshots/` and on mean/std/p99 luminance against the Stage 1
baselines:

| Round | Run | What the frames showed | Fix |
|---|---|---|---|
| 1 | `50075561921` | e2e script did not compile (two typed-inference errors: `world` is a local of `_run()`, and `want_glass`/`n_motes` were inferred from `Variant`) — run timed out at 240 s | `main.world`, explicit types |
| 2 | `50076148443` | dust read as **snow** (all 46 motes in one plane, 1 cm, alpha 0.38); the Room 17 "doorway spill" quad sat in the plate camera's line of sight and blew the studio to mean luma **0.54** (were 0.19); hall far end unreadable | motes 34/window spread through the shaft volume, 6 mm, alpha 0.13; spill quad removed; ambient 0.55 → 0.62, fog density 0.30 → 0.20 |
| 3 | `50077790883` | frames good, but the boot smoke test overran 25 s — Stage 2 had doubled software-GL frame time (66 → ~145 ms) | small meshes (< 0.35 m) stop casting shadows (30 shadow passes draw them for nothing); boot budget 25 → 40 s |
| 4 | `50079044601` | shafts crossed the hall like laser beams; Room 17 paper blew out to white; dust-drift assertion flaked on a single mote's zero crossing | shafts 1.6 → 1.25 m, alpha .22; `R17BulbLight` 1.40 → 1.15, `FamPortraitWallLight` 1.05 → 0.92, `StudyDeskLight` 1.25 → 1.10; drift asserted across 8 motes |

Final numbers (mean RGB / std / p99 against the Stage 1 baseline): hall
0.080/0.063/0.040 (was 0.093/0.068/0.039) with p99 0.34 (was 0.26) — slightly darker,
clearly more contrast; entrance 0.154 (was 0.127); study 0.230 (was 0.155) with the window
now showing the dusk instead of a black hole; family room 0.279 (was 0.202); Room 17 0.269
(was 0.191) with the plate camera, archive box and backdrop reading clearly.

Cost: e2e 46 s → 62 s, boot 240 frames 16 s → 25 s on llvmpipe. The target laptop remains
unmeasured (see `docs/KNOWN_LIMITATIONS.md`); the shadow-pass reduction is the part that
also helps real hardware, where draw-call submission — not fill rate — is the cost.

Known cosmetic residue: a thin warm specular streak on the hall's south wall where the
smooth mirror glass catches the pendant at a grazing angle. Physically plausible, left as is.

---

## 3. Phase 2.5.1B — technical fixes from the audit

The Phase 2.5.1 audit produced 31 findings. This pass fixed every technical one that
could be fixed and *verified* in this environment; visual findings (shaft falloff, room
luma, typography scale, photo viewer) were deliberately left for the visual pass.

| ID | Severity | Root cause | Fix | Verified by |
|---|---|---|---|---|
| T1 | Critical | `_on_pause_load()` closed the menu *before* the load could fail, leaving a paused world with no UI and a dead ESC | validate `has_loadable_save()` first; `_load_from_disk()` now returns success/failure; failure keeps the menu open with a status line | e2e: "LOAD refuses an unreadable save without leaving the pause menu" (mode=8, open=true, paused=true) |
| T2 | High | title CONTINUE reported its error through the HUD, which is hidden in TITLE mode | title gates CONTINUE on loadability, owns a status line, and a failed launch-time load opens the title instead of a bare screen | e2e: "pause LOAD is disabled when the only save is unreadable", "title-screen messages reach a visible status line" |
| T9 | Medium | save reader demanded an exact version match and had no fallback | accept `MIN_SUPPORTED_SAVE_VERSION..SAVE_VERSION`, migrate additively, keep `last_frame_save.bak.json`, validate the summary the same way, delete both on delete | e2e: "a corrupt live save falls back to the backup copy" (world={"stage":"one"}) |
| T18 | Medium | `_say()` always wrote to the HUD | routes to title status, pause status or HUD toast depending on mode | e2e title-status assertion |
| T10 | Medium | shutter + mirror flash fired before the target was validated | validate first; a refusal is a quiet dry click (`_refuse_capture`) | e2e: "a refused exposure fires no flash" (flash=0.00) |
| T13 | Medium | per-line reveal tweens were untracked and outlived their labels | tweens tracked in `_reveal_tweens`, killed on close and on rebuild | 13 engine warnings per run → **0**; e2e: "reader reveal tweens are released on close" (before=8, after=0) |
| T20 | Low | `PLAYER_EYE_HEIGHT` / `INTERACT_RANGE` were duplicated in the scene | `Player._ready()` applies both from `GameSettings` | parse + full e2e run (no regression) |
| T22 | Low | corner label string rebuilt every frame | rebuilt only when area or minute changes | full e2e run |

**Still open after this pass (technical):** T21 exit-time leak warnings (needs a
`--verbose` capture to attribute), T23 audio bus layout, T24 unused `knock.wav` /
`clock_tick.wav`, T7 Windows export (no export templates in this environment), T12
committed `.import` settings (needs a Godot import run), T11 draw-call reduction (needs a
measured frame time on real hardware first).
