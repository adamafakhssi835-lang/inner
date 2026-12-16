# RECOMMENDED NEXT STEPS — THE LAST FRAME, after Chapter 01

Chapter 01 "The Assignment" is a complete chapter: 5 connected rooms, 21 evidence items,
3 capture points, 2 comparison puzzles, reliability judged by the player, save/load v2,
settings, pause, chapter completion — verified end to end in CI (154 checks). The list
below is ordered by value per hour for a small team. Items marked **[verify first]**
address the gaps that could not be closed in CI (see `docs/KNOWN_LIMITATIONS.md` §1).

---

## 0. Before writing any new content — close the verification gaps

1. **[verify first] Run on the real target laptop** (i5-6300U / 8 GB / integrated
   graphics). Open in Godot 4.3, run at 1280×720 with an FPS overlay, walk all five
   rooms. Record the frame rate in `docs/TESTING_REPORT.md`. First knobs if under 30 FPS:
   shadow size/distance in `project.godot`, then drop `OmniLight3D` shadow counts in the
   area builders.
2. **Listen to the mix.** All 20 WAVs play in CI but nobody has heard them: check loop
   seams of `ambience_room` / `wind_outside`, relative loudness of `shutter` vs `ui_click`,
   and that `whisper_swell` on the completion card is not jarring.
3. **Human playthrough ×2** with a stopwatch: does the hall puzzle read from the
   viewfinder hint + REPOSITION text alone? Is the portrait comparison's "cannot tell
   which was altered" verdict read as intentional? Does 30–45 min hold? Log findings in
   `docs/TESTING_REPORT.md`.
4. **Export a Windows build** once: add a Windows Desktop export preset, export, run the
   `.exe` on the laptop, and note the exported size + startup time in `README.md`.
5. **Sanity-check 4.4** (unreleased features aside): open the project in the latest
   stable 4.x, run the e2e test, note any deprecation warnings.

---

## 1. Chapter 02 — "The Second Floor" (next content block)

The Chapter 01 ending deliberately leaves these threads open; Chapter 02 should pick up
at least two of them:

| Thread from Chapter 01 | Suggested Chapter 02 payoff |
|---|---|
| The survey blueprint (E002) shows a doorway in the hall's north wall that "does not exist" — Room 17 was behind it | The blueprint also marks a **stair down** at the back of Room 17; the second night starts there |
| "You were expected, Mr. Cole." (A2) — Adrian Cole's assignment is not the player's | A second assignment file addressed to the player, dated later; compare the two files (a third puzzle type: document vs document) |
| The plate camera was *turned* between 1974 and tonight (C3) | Someone set it up again — the second night's Room 17 shows it re-aimed at a new subject; a new capture point with a moving target |
| C2 (four figures vs three) is unresolved by design | Do not resolve it in Chapter 02 either — instead add a **third** portrait with two figures so the set cannot be reconciled, and let the player choose which one they trust (the reliability selector already exists for this) |
| The front door is bolted from outside | Chapter 02 opens with the door **open** — the player can leave the house, and choosing to is a real ending |

## 2. Systems work (in priority order)

1. **Rendered capture upgrade (optional):** replace the capture-point exposure lookup with
   a real viewport capture routed through the same `photo_library.capture()` API — the
   library, gallery, journal and puzzles need no changes. Keep the capture-point check as
   the framing rule.
2. **More comparison puzzles with one new mechanic:** e.g. a *timeline* comparison (which
   of two letters was written first) that needs the player to pick an order rather than a
   detail. The puzzle JSON schema is already data-driven (`data/puzzles/*.json`).
3. **Journal search/filter** once evidence passes ~30 items; the five tabs stay, add a
   text filter and a "pending only" toggle.
4. **Key rebinding + gamepad** — input actions are already named in `project.godot`;
   add a remap screen (settings screen already persists to `user://settings.cfg`).
5. **Autosave + 3 slots** — save format v2 is a single JSON; add slot selection to the
   pause / title menus.
6. **Subtitles for recordings** on screen while the WAV plays (currently the transcript is
   in the reader only).

## 3. Content / polish backlog (cheap wins)

- A short "previously" card on Continue for players returning mid-chapter.
- Per-room ambient one-shots (a floorboard in the hall when the hidden door opens).
- A clearer first-minute nudge for the camera: the operating card (N1) is on the study
  desk, but the hall capture point is reached first — consider a one-line hint from the
  viewfinder the first time it is raised.
- Portrait frames: slightly distinct wood tones so the A/B sides are distinguishable at a
  glance in the comparison screen.
- Localisation-ready string extraction (all text currently lives in scripts/JSON).
- Accessibility: text-size setting and a "reduce motion" toggle for head-bob.

## 4. Housekeeping

- Keep `tests/e2e_playthrough.gd` growing one check per new requirement; validate new
  interactable stands against the actual colliders before pushing (the stands are the
  fragile part of the test, not the game logic).
- Refresh `docs/verification/` and `docs/screenshots/` from `ci_out/` after the final
  green run of every chapter.
- The deliverable ZIP (`/home/user/THE_LAST_FRAME_chapter01.zip`) packs the project
  without the CI artifacts; rebuild it after each documentation refresh.
