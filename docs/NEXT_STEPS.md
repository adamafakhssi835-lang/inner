# RECOMMENDED NEXT STEPS — THE LAST FRAME, after Phase 1

Phase 1 is a complete, playable loop: title → explore → read → photograph → compare →
deduce → the room changes → the door opens → ending, with evidence, journal, save/load and
audio hooks. The list below is ordered by what gives the most value per hour of a
zero-budget, single-developer effort. Items marked **[verify first]** address gaps that
Phase 1 could not close (see `docs/KNOWN_LIMITATIONS.md` §1).

---

## 0. Before writing any new content — close the Phase 1 verification gaps

These are small tasks and every one of them de-risks everything that follows.

1. **[verify first] Run on the real target laptop.** Open the project in Godot 4.3 on the
   i5-6300U / 8 GB / integrated-graphics machine, run it at 1280×720, turn the FPS overlay
   on (or add a small debug label toggled by a key) and walk the room while looking at the
   window light and the dust. Record the real frame rate in `docs/TESTING_REPORT.md`.
   If it is below 30 FPS, the first knobs are: shadow map size (`project.godot` →
   `directional_shadow/size` → 512, and `directional_shadow_max_distance` → 7 m), then
   turning the shadow off for the sun and relying on the omnis, then reducing the
   `Environment` fog and tonemap adjustment.
2. **[verify first] Listen to the audio on real hardware.** Check that the ambience /
   wind loop seams are not audible, and balance one-shot volumes (`AudioManager.play`
   gain values in dB). The WAVs were never heard outside Godot's dummy driver.
3. **[verify first] Do one human playthrough** with someone who has not read the
   walkthrough, timing it. Ask: did the notice → letter → archive print → camera →
   compare chain read as a hint rather than as a fetch list? Adjust the note texts
   (`study_room.gd` / `data/documents/*.json`) accordingly.
4. **Export a Windows build** (Project → Export → Windows Desktop, install 4.3 templates)
   and run the `.exe` once. Commit the export preset (`export_presets.cfg`) only if it
   does not contain machine-specific paths.

---

## 1. Quick wins (1–2 days each, visible to the player)

- **Real highlighting on the comparison screen.** Draw numbered/coloured boxes over the
  differing regions of each image, toggled by hovering a detail in the tick list, so
  "highlight differences" is visual. The puzzle JSON already has the detail ids; add
  `rect_a` / `rect_b` (normalised 0–1 rects) per choice and a small `_draw()` overlay in
  `comparison_screen.gd`.
- **Make the two family portraits pixel-aligned.** Regenerate `photo_family_after.jpg`
  as an edit of `photo_family_before.jpg` (same base image, figure removed) so flicking
  `SWAP A ⇄ B` reads as a clean "she is gone" rather than two similar pictures.
- **Settings screen** (reuse the pause menu style): mouse sensitivity, master volume,
  fullscreen toggle, and key rebinding via `InputMap.action_erase_events` /
  `action_add_event`. Persist to `user://settings.cfg` (`ConfigFile`).
- **Catalog validation at load.** In `GameState.load_puzzles()` and the autoloads, check
  that every `left_id`/`right_id`/`photo_id`/`evidence_id`/`document_id` reference exists
  and `push_warning` with the exact missing id. This class of bug (`photo_portrait_now`)
  cost a CI round-trip in Phase 1.
- **A small "controls" card in the HUD** for the first 20 seconds of play (or keep only
  the pause-menu controls list if playtests say the intro card is enough).

## 2. Make the room itself carry more of the mystery

- **A second scripted room change** that is visible without the portrait: e.g. after the
  chair deduction the chair in the 3D room could subtly rotate a few degrees while the
  lights dim for a beat (today the chair is static and only the portrait changes). A
  tween on the chair pivot is cheap and reinforces "the room does not agree with itself".
- **Dust/light reaction:** pulse the window daylight energy and dust drift speed for a
  second when the room changes, to draw the eye to the portrait wall (all three signals
  already exist: `sun`, `DustMotes`, `PortraitInteractable`).
- **More readable clues in 3D space:** the notice on the door, the letter, ledger, slip
  and recorder are already openable from the shelf; add one physical prop that hints at
  the optional portrait puzzle (e.g. a household register with a torn page on the desk)
  and wire it as a `ReadableInteractable` with a new `doc_household.json`.
- **A third capture point** on the desk itself (giving an exposure that includes the
  scattered documents) to demonstrate that the capture-point system is data-driven, and
  to reward players who try photographing other things.

## 3. Upgrade the photography mechanic (the core of the game)

Phase 1 deliberately used capture points (`PhotoVariants.resolve_exposure`) so the puzzle
is deterministic. The upgrade path is already isolated:

1. Replace `CapturePoint` lookup with a real capture: `Viewport` + `SubViewport` of the
   current camera render, saved to an `ImageTexture`, stored on the `PhotoRecord` as
   `captured_image`. Keep the capture-point ids only as *subjects* that add the authored
   `PhotoRecord` metadata and evidence (so the puzzle logic still keys off "the study
   corner exposure exists").
2. Optionally add a "framing quality" check: the shot only registers as an exposure of
   the study corner if the corner's capture point occupies enough of the frame
   (`camera.unproject_position` bounding box), and the room is not too dark.
3. Keep the authored image as the fallback / "the print as the house wants it
   remembered" — it even fits the fiction (the letter says the print shows what the house
   wants remembered).

## 4. Content for Phase 2 (one more room, one more puzzle, one more hour)

The fiction already gestures at it: the ending text says *"the next room is the same
room, an hour later — and the chair has moved again"*.

- **Second location:** the first-floor corridor or the room below the study, built the
  same procedural way; a new `StudyRoom`-style builder script, same interactable scripts.
- **Third puzzle** built entirely from data (`data/puzzles/puzzle_*.json`) with a new
  evidence type (`timeline`?), a door/cellar unlock as its consequence, and a new
  environmental change flag — the current `GameState` flag system and
  `PortraitInteractable`-style listener pattern generalize directly.
- **An antagonist-free escalation hook:** the wire recorder could start playing a
  different reel on a second visit (swap `rec_reel4.json` content via a variant field), and
  the corridor could gain a second exit that was not there before. All of it is
  state-based; no AI, no NPCs, no combat — which keeps the game inside the one-developer,
  zero-budget envelope.
- **Timeline structure** in the journal (a third tab listing events by in-game clock time)
  so the player can cross-reference the 3:17 a.m. ledger, the 12 November 1974 photograph
  and the 21:47 arrival.

## 5. Engineering hardening

- **Move the room layout out of script.** Either move the furniture/interactable
  placement into an editable `.tscn` scene (the interactables are already `Area3D` +
  `CollisionShape3D` + script), or into a `data/room_layout.json` the builder reads.
  This is the single biggest maintainability gap in Phase 1.
- **Convert catalogs to `.tres` Resources** (`PhotoRecord`, `EvidenceItem`,
  `DocumentRecord`, `PuzzleDefinition` are already `Resource` classes) so the editor can
  validate them, while keeping the JSON as the authoring format and adding an import
  step or simply loading either form.
- **More automated checks:** unit-style script tests for `GameState` / `EvidenceManager`
  logic (currently only the e2e playthrough exercises them), a check that every JSON
  parses and every referenced id exists, and a screenshot-diff smoke for the main
  screens.
- **Clean shutdown:** release the autoload-held resources on `NOTIFICATION_WM_CLOSE_REQUEST`
  or in `_exit_tree()` to remove the `resources still in use at exit` notice.
- **Localisation-ready text:** move all strings out of scripts into a `tr()` table if a
  second language is ever wanted. Not needed otherwise.
- **GDScript warnings pass:** run the project with "treat all warnings as errors" in the
  editor once and fix the remaining ones (typed math is already in place).

## 6. Polish for a public demo (if the prototype is shown to players)

- Trailer-ready moments: the portrait shimmer + the door knock (already the strongest
  beat); consider a 0.3 s black dip when the door opens to sell the transition into the
  corridor.
- Add a "chapter title" card at the start of the ending ("THE LAST FRAME — End of Phase 1")
  with the run statistics already present on the ending card.
- Accessibility: font-size option for the journal (the body is 14–16 px at 720p),
  subtitle-style captions for the recordings, and a toggle for head-bob.
- A press-kit folder with the 20 curated screenshots in `docs/screenshots/` and a
  one-paragraph pitch.

---

### Suggested order of work

1. §0 verification on real hardware (days 1–2)
2. §1 comparison highlighting + aligned portraits + settings (days 3–6)
3. §2 second room change + one more clue prop (week 2)
4. §3 real capture upgrade (week 3)
5. §4 Phase 2 content (weeks 4+), with §5 hardening folded in as you go
