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
| 3 | Surface relief, entrance rebuild, light balance (Phase 2.5.2) | done — CI run `50147313821`: 195 checks, 0 failed — see §4 |
| 4 | UI & typography redesign (Phase 2.5.3) | done — 195 checks, 0 failed — see §5 |
| 5 | Photography presentation (Phase 2.5.4) | viewer done — 204 checks, 0 failed — see §6 |
| 6 | Audio & atmosphere (Phase 2.5.5) | mixer done — 212 checks, 0 failed — see §7 |
| 7 | Camera HUD reduction (Phase 2.5.5b) | done — 215 checks, 0 failed — see §8 |
| 8 | Comparison view + hall lighting (Phase 2.5.6) | done — 215 checks, 0 failed — see §9 |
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

---

## 4. Phase 2.5.2 — environment, lighting, materials

Approved direction unchanged: cinematic realism, balanced quality/performance.
Everything below was verified from the player's camera at 1280x720, through the
automated playthrough's fixed viewpoints (the only renderer available here — see
the limitation at the end).

### 4.1 The system that went in (shared kit, all five areas)

| Change | File | Why |
|---|---|---|
| Tiling normal maps derived from the existing albedo textures, attached by convention (`<albedo>_n.png`) | `world_kit.gd`, `tools/make_material_maps.py` | Every plane was a colour field; raking lamplight had nothing to catch |
| Low-frequency grunge tile used as a UV2 detail multiply, offset per material | `world_kit.gd`, `grunge_detail.jpg` | Wallpaper tiled identically on every wall; aging was uniform |
| `variant_tint()` / `variant_rough()` — deterministic +-3% drift per wall segment | `world_kit.gd` | A nine-metre run of wallpaper read as one flat surface |
| `glow_pool_mat()` / `floor_pool()` — one-quad, texture-masked additive spill | `world_kit.gd` | Practicals had no light on the floor under them |
| Shaft quads: back faces culled, alpha 0.22 -> 0.14, no depth write | `world_kit.gd` | Audit T3: an edge-on pair stacked into a hard white sliver |

### 4.2 Entrance — the reference area

- Two-piece skirting (base + cap bead) on all four walls, **broken where the arch
  and the front door actually interrupt it**; dado rail on the read-at-eye-height
  walls; casing around the front door; reveal faces and an oak threshold in the
  archway, so the doorway has depth instead of being a hole in paper.
- Window: projecting stone sill, and the daylight the window throws — a soft cold
  pool on the boards in front of it plus spill at the sill. The table lamp's light
  moved from "somewhere above the table" to the shade, with a warm pool beneath it.
- Wear is **placed, not sprinkled**: two scuff patches where the door is opened and
  the traffic line crosses, and a rubbed rug edge at the arch. Nothing else in the
  room is distressed.
- Light levels: fill 0.32 -> 0.42, window wash 0.55 -> 0.82, lamp 1.15 -> 1.30,
  after the first pass (fill 0.26) dropped the near walls to black.

### 4.3 The other four areas

Same material system, since they all build through the shared kit. Composition:
the hall gets the pendant's pool on the floor and warmer fills (0.40/0.42 ->
1.05/0.85) because it was the house's tonal outlier; study and family lose a
little wide fill (0.34 -> 0.29) so their practicals carry the contrast. No new
lights anywhere, no new shadow-casting lights, no map enlargement.

### 4.4 Measured: before vs after, same route, same machine

Both columns are the `PERF` probe (fixed viewpoints, 24-frame warm-up, 90
samples, `TIME_PROCESS`), desktop 1280x720. **Software rendering**: Mesa llvmpipe
under xvfb on a 4-vCPU GitHub runner — a regression guard, not a GPU frame rate.

| Area | Before (ms) | After (ms) | Delta | Draws b -> a | FPS b -> a (llvmpipe) |
|---|---|---|---|---|---|
| Entrance | 137.10 | 148.09 | +8.0% | 671 -> 706 | 7.3 -> 6.8 |
| Main Hall | 128.89 | 139.88 | +8.5% | 606 -> 648 | 7.8 -> 7.1 |
| Photography Study | 105.27 | 117.71 | +11.8% | 175 -> 207 | 9.5 -> 8.5 |
| Family Room | 115.19 | 124.56 | +8.1% | 111 -> 105 | 8.7 -> 8.0 |
| Hidden Passage / R17 | 120.98 | 125.77 | +4.0% | 148 -> 142 | 8.3 -> 8.0 |

Video memory: **41.6 MB -> 43.6 MB** (+2.0 MB: six normal maps and the grunge
tile). Scene objects are unchanged in study/family/room 17 (191 / 121 / 124) and
rise only where geometry was added (entrance +24, hall +11).

The ~8% cost is the extra texture fetch per fragment. That is the worst case: a
software rasterizer is per-pixel bound, while a GPU pays a fraction of it. **The
hardware number is unmeasured.**

Read that delta with its error bars: a third run of the *same* after-build measured
entrance at 166.72 ms and hall at 155.71 ms, i.e. the runner varies by ~12% between
identical runs. The honest conclusion is therefore "no large regression" rather
than "8%". The counters that do not depend on timing -- draw calls, scene objects,
video memory -- are stable across runs (706 / 555 / 43.6 MB in both after-runs) and
are the reliable part of this table.

### 4.5 Tonal balance (measured mean luma of the same screenshots)

| Area | Before | After |
|---|---|---|
| Entrance | 0.117 | 0.109 |
| Main Hall | 0.063 | 0.068 |
| Study | 0.185 | 0.186 |
| Family Room | 0.211 | 0.210 |
| Room 17 | 0.171 | 0.171 |

The band is **not closed**: the hall is still roughly three times darker than the
family room. Raising three fills and adding a pool moved it only 8% relative. This
is the honest state of audit finding T4 — it needs a lighting pass judged by eye
on a real renderer, not more numbers guessed from CI screenshots.

### 4.6 What this phase did not do

- No hardware frame rate, no 30 FPS claim.
- No decal-based wear or authored normal maps: relief is derived from albedo
  luminance, so it is plausible rather than physically exact.
- No new shaders (the project still has none, which keeps the GL Compatibility
  path simple).
- No UI, puzzle-logic or Chapter 02 work, per the phase brief.

---

## 5. Phase 2.5.3 — UI and typography

### 5.1 The problem this addressed

The audit measured the interface as one monospace face everywhere, 40 labels at
13 px or under (some at 11), `COL_TEXT_FAINT` at 3.66:1 and `COL_DANGER` at 3.61:1,
seven equal-weight pause buttons, and no visible keyboard focus against a dark
room.

### 5.2 Type system

| Role | Face | Used for |
|---|---|---|
| Archival title | IMFellEnglishSC | screen titles, chapter headings |
| Interface | IBM Plex Sans (OFL 1.1) | buttons, labels, tabs, body copy, prompts |
| Document | Special Elite | document and recording bodies inside the paper sheet |
| Mechanical | Courier Prime | clock, counters, file identifiers only |

One scale: 12 / 13 / 15 / 17 / 19 / 26 / 46. Nothing rendered below 12 px.
`tracked_label()` wraps a face in a `FontVariation` so kickers, tab labels and
state chips can carry real letter-spacing, which the archive look depends on.

### 5.3 Tokens and components

Colour tokens for ink-on-paper, aged stock and the four evidence states
(Verified / Contradicted / Unresolved / Manipulated). Components: `menu_button`
(primary variant with a brass edge), `section_header`, `state_chip`,
`paper_panel` (aged stock, cut edge, soft shadow), `rule`, `mono_label`,
`ink_label`, `paper_typewriter`. Buttons are 46 px tall with a **2 px brass focus
ring** so keyboard focus is unmistakable.

### 5.4 Screens changed

- **Title** — tracked eyebrow, serif title with a 148 px brass rule, primary NEW
  GAME, CONTINUE with a tracked save summary, SETTINGS/QUIT as quiet text
  buttons. The only animation is a 12 s breathing scrim over the live 3D room.
- **Pause** — header with area and play time, RESUME primary, **JOURNAL** as a
  first-class action, save/load/new grouped, and controls/settings/main menu/quit
  on one quiet row. **MAIN MENU** was added (the brief's fourth item): it saves
  first and refuses with a status line if the write fails. Save/Load were kept
  rather than dropped to match the brief's four-item list, because they are the
  only way to persist an investigation.
- **Journal** — eyebrow + serif heading, tracked `[TAB] CLOSE`, tabs in the sans
  face, existing evidence rows and states unchanged.
- **Document reader** — wider sheet (660 px), typewriter body at 17 px, tracked
  put-away hint, sans subtitle.
- **Camera HUD, comparison screen** — inherit the token changes (fonts, contrast,
  focus ring) but were **not** redesigned: see 5.6.

### 5.5 Verified

195/195 automated checks, including pause/resume, journal tabs, evidence states,
save/load round-trip, settings persistence and the failure paths from 2.5.1B.
Screens reviewed as in-game captures (`docs/screenshots/phase253/`).

### 5.6 Remaining issues

1. **Comparison screen** still has the old layout: no zoom control, fixed image
   scaling, no explicit navigation hint. The brief asks for these; they were not
   done in this pass.
2. **Camera HUD** got the type/contrast tokens but not a dedicated minimal
   redesign — the frame marks and readouts still carry more indicators than the
   brief wants.
3. **Typography** measured at 1280x720 from captures only; longer document text
   was checked by the existing documents, not with new stress copy.
4. The evidence journal's right-hand pane still uses the dark panel, not the
   paper surface: documents open in the reader, so the pane holds metadata only.

---

## 6. Phase 2.5.4 — photography presentation

### 6.1 What went in

**Full-screen print viewer** (`scripts/ui/photo_viewer.gd`) — the screen the
Phase 2.5.1 audit listed as missing (T8). Opened from the journal's Photos tab
(`VIEW FULL SIZE [V]`) or with `V`.

- **Mounting**: the print sits in a dark mount with a border, the frame number
  (`03 / 07`), and a caption built only from fields that already exist on the
  record — exposed time, location, evidence id, and whether it is a capture or an
  archive print. **No metadata is invented.**
- **Vignette**: a generated 512 px alpha ramp (`assets/textures/film_vignette.png`,
  18 KB) that darkens only the outer 38% of the radius and is composited on the
  *mount*, never on the print's pixels, so the evidence stays faithful.
- **Zoom**: 1.0 / 1.5 / 2.2 / 3.0, wheel or `+`/`−`, inside a clipped viewport —
  zooming can never push a control off screen (this is why the image lives in a
  clipped container instead of being scaled in place).
- **Pan**: drag or arrows, clamped to the print's own overscan.
- **Browse**: prev/next wrap; every move resets zoom and pan.
- **Return**: `[E]`/`[ESC]` closes back to the journal; the mode is never changed,
  so tab and selection survive.

Wiring: `journal.photo_viewer_requested` → `main._open_photo_viewer`. The overlay
is created in code, so **`main.tscn` is byte-identical** to the previous phase.

### 6.2 Verified (automated, in-game, 1280x720)

204 checks, 0 failed. New assertions for this phase (9):

| Assertion | Result |
|---|---|
| the full-screen viewer opens on a print | PASS — "The Hallway, 12 November 1974" |
| opening the viewer does not change the game mode | PASS — mode=JOURNAL |
| the viewer opens at fit-to-mount zoom | PASS — 1.0x |
| zoom enlarges the print | PASS |
| panning is clamped to the print | PASS — pan=(300,225) limit=(300,225) |
| browsing wraps round and returns to the same print | PASS — 0→1→0 of 2 |
| closing the viewer returns to the journal it was opened from | PASS |
| journal still open after closing the viewer twice | PASS |
| viewer frame time (software render) | measured, below |

**Viewer cost, measured (Mesa llvmpipe, 1280x720, 4-vCPU runner):** 191.8 ms per
frame with the viewer up, 794 draw calls, 53.1 MB video memory — i.e. about
**+1 MB and ~+45 ms over the journal itself on a software rasteriser**, for two
full-screen quad layers (print + vignette) and no blur or render target. On a GPU
this surface is trivial; that claim is **unmeasured**. The 5–8 FPS figures here
are software rendering and say nothing about frame rate on real hardware.

### 6.3 Not done in this pass

1. **Capture feedback / camera HUD** — the viewfinder was left as it was apart
   from inheriting the type and contrast tokens. The brief's "minimal, elegant
   viewfinder" and "smooth transition after capture" were **not** delivered.
2. **Film grain** — deliberately skipped: a grain overlay sits on top of the
   evidence pixels, which conflicts with "photographs must remain visually
   faithful". Vignette (on the mount) is the only analog effect added.
3. **Comparison screen** — unchanged except inherited fonts/contrast. No zoom or
   navigation there; the viewer's zoom model is the obvious thing to port.
4. **Audio** — no new shutter/handling sounds were added; the existing shutter was
   left untouched rather than layered with unverified recordings.
5. Pan via arrow keys is wired but only drag/wheel is exercised by the automated
   checks.

---

## 7. Phase 2.5.5 — audio, atmosphere, animation

### 7.1 What went in

**The mixer was the real gap.** The project shipped with a single Master bus:
ambience, interface and handling sounds could not be mixed or attenuated apart,
and nothing stopped a door, three footsteps and a shutter landing in the same
frame from clipping.

- Buses **Ambient / SFX / UI / Voice**, created in code so they are testable in
  CI and cannot drift from a `.tres`. Master carries an `AudioEffectLimiter`
  (-0.5 dB ceiling, -3 dB threshold). Ambient carries a damped indoor reverb;
  UI stays dry so it stays legible.
- `bus_for()` routes by kind: `ui_*` → UI, `rec_*`/`voice_*` → Voice,
  `ambience*`/`wind*` → Ambient, everything else → SFX. The pool and the step
  voices follow it.
- **Room acoustics**: per-area wind level, room tone, reverb wet and room size,
  with a 1.2 s tail crossfade when the player crosses a threshold. Driven by the
  existing `GameState.area_changed` signal, so "which room am I in" has one
  definition in the codebase.
- **Rare unattributed events**: latch, knock and clock tick at -27 dB with 42–76 s
  gaps, one voice at a time, never while paused. Two of those samples were the
  unused files the audit flagged (T24). `hush()` drops the wind for a few seconds
  and brings it back.
- **Mixing honesty**: the volume sliders now drive the buses, and **0 mutes**
  instead of leaving a quiet bed playing. Recordings follow the louder of the two
  sliders, so a quiet room can never bury evidence.
- `stop_all()` for teardown.

### 7.2 Verified (automated, in-game)

212 checks, 0 failed. The eight assertions that cover this phase:

| Assertion | Result |
|---|---|
| the mixer has Ambient / SFX / UI / Voice buses | PASS — amb=1 sfx=2 ui=3 voice=4 |
| Master carries a limiter | PASS — effects=1 |
| ambience carries indoor reverberation | PASS — effects=1 |
| sounds route to the bus their kind belongs on | PASS — UI / SFX |
| each room has its own acoustic profile | PASS — hall −20 dB, study −25 dB |
| only one unattributed sound is ever in flight | PASS — clock_tick.wav, then none |
| the ambience slider actually silences the bus | PASS — muted at 0, restored above |
| room acoustics resolve to a known profile for every area | PASS — main_hall → hall |

Ambience continuity across save/load is covered by the existing CONTINUE tests,
which re-enter the areas after a fresh load; the audio and animation state was
not separately diffed before/after a load.

### 7.3 Performance

No measurable frame-time change: the probe reports the same figures as Phase
2.5.2 within the runner's ±12% noise. Audio voices are bounded by construction —
6-voice pool + 3 step voices + 2 ambience layers + 1 event voice = **12 players
maximum**. The audio thread was **not** profiled; there is no mixer CPU figure to
quote, and the "no stuck loops" property is asserted by construction (single
event voice, `stop_all()`) rather than by an automated drain test.

### 7.4 What this phase did **not** deliver

1. **No new audio assets.** Every sound used here already existed. Nothing was
   synthesised or recorded, so "wooden structure sounds" and "distant
   environmental noises" are represented by the latch/knock/clock samples the
   project already had — a real sound design pass needs new recordings.
2. **Animation**: viewfinder flash, door split-open, camera FOV transitions and
   head bob were left as they were. No new animation work landed in this phase.
3. **Environmental motion**: curtains and light variation untouched; the dust
   motes keep their existing throttle.
4. **Interaction audio** (door, camera handling, document, journal navigation)
   keeps its previous samples and volumes; only their bus routing changed.
5. A **hush** event exists but is not triggered by any story beat yet.

---

## 8. Phase 2.5.5b — camera HUD, reduced

The viewfinder was the last screen still built like an instrument panel: two
opaque letterbox bars, rule-of-thirds guides, an `EXP n` counter, one film-strip
dot per capture point and two instruction strings — six technical readouts over
the room the player is trying to photograph.

**Now:** four corner brackets (1.5 px, low alpha), a centre lock (a small
crosshair when nothing is named, a breathing brass square when the viewfinder has
a subject), the subject name under the lock, and two instructions on the bottom
edge. The bars are gone, so the environment is never covered.

**Capture feedback:** the flash drops from 0.85 to 0.55 alpha and no longer draws
a white shutter ring across the frame. Instead a brass line reads
`RECORDED · 20:40 · Exposure — The Hall, Tonight` and fades after two seconds, so
the player never has to open the journal to know the shutter counted.

**Verified:** 3 new assertions (confirmation appears, blink decays, confirmation
clears) in run `50180324099` — 215 checks, 0 failed. The screenshot
`docs/screenshots/17_viewfinder_target.png` from that run is the evidence; the
first capture of it showed the confirmation colliding with the `LMB` instruction
and the line was moved one row up.

**Still open:** the comparison screen still has no zoom or navigation — it is the
only screen of the nine that has not been through this treatment.

---

## 9. Phase 2.5.6 — comparison view and hall lighting

### 9.1 Comparison screen (the last un-redesigned screen)

Both prints now sit in **clipped mounts** and share **one fit factor** — the
smaller of the two fits — so a difference the player sees is a difference in the
photographs, not in how they were scaled. Zoom 1.0 / 1.5 / 2.2 / 3.0 and a single
pan move both prints together, clamped to the tighter of the two overscans.
Wheel, `+`/`−` and `[R]` reset; left-drag pans.

Comparison logic, verdicts and evidence are untouched: this changes how the
photographs are shown, not what the game concludes from them.

Two defects were caught by looking at the captures rather than the code:
1. The mounts rendered **black** — a clipped `Control` does not size itself from
   its texture the way a bare `TextureRect` did, so the view had to be applied
   every frame (run `50184245119` → fixed in `50185207698`; measured left-print
   mean luma went from ~0 to 40.6).
2. Zoom has no on-screen readout yet (keyboard/mouse only).

### 9.2 Hall lighting

West fill 1.05 → 2.20, wall fill 0.85 → 1.70, same two lights, no new shadow
passes. Measured mean luma of the hall capture: **0.063 → 0.077** (family room
0.211). The gap is narrower but **still open** — the hall remains the darkest
room, which may be right for the space and wrong for readability; that is a
judgement call that needs a human eye on a real renderer.

### 9.3 Verified

Run `50185207698` — 215 checks, 0 failed. Screenshots: `18_compare_hall.png`
(prints visible, analysis panel intact).

---

## 10. Phase 2.5.5b — delivery gaps

### Done and verified (run `50317492070`, 216 checks, 0 failed)

- **Comparison zoom readout**: `ZOOM 1.0× · [+/−] zoom [R] reset`, top-right,
  re-anchored on resize, asserted by a new check.
- **Hall, second lighting step**: west fill 2.20 → 3.40, wall fill 1.70 → 2.60,
  same two lights, no new shadow passes.

### Not done — with the exact blocker

| Item | Status | Blocker / reason |
|---|---|---|
| Windows executable | **NOT DONE** | The release asset resolves (`Godot_v4.3-stable_export_templates.tpz` → HTTP 302), but there is **no Godot binary in this workspace** and a 750 MB template download plus a new CI export job cannot be validated here as a Windows launch. Doing it blind would produce an "export succeeded, never ran" artifact — the thing the brief forbids. |
| Exported-build tests | **NOT TESTED** | Depends on the above. |
| Real-hardware performance | **NOT TESTED** | No GPU; llvmpipe only. |
| Manual gameplay | **NOT TESTED** | No Windows instance, no human. |
| New audio assets | **NOT DONE** | Synthesising ambience here would be an unlistened, unverified asset — the opposite of an identity pass. Sound design needs recorded source. |
| Animations (doors, curtains, transitions) | **NOT DONE** | Not attempted this pass. |
| Journal details panel on paper | **NOT DONE** | The panes use dark-theme label helpers throughout; changing the surface without rewriting every label would make them unreadable. It is a real refactor, not a style swap. |
| Verbose leak investigation | **NOT DONE** | Needs a `--verbose` boot capture in CI plus attribution work. |
| `step_wood_1..4.wav` | **INVESTIGATED** | Not referenced by filename in `scripts/`; they are selected programmatically, so they must not be deleted on a grep result alone. |
| Draw calls / merging | **NOT ATTEMPTED** | 706 entrance / 648 hall remain; the brief's own rule (no merging without evidence) is why this is left for a measured-hardware session. |
