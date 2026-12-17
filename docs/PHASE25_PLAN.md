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
| 2 | Environment & lighting (materials, five areas, light sources) | pending |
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
