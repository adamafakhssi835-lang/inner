# Screenshots — real captures from the automated playthrough

These 27 PNGs were written by the end-to-end test
(`tests/e2e_playthrough.tscn`) during its last fully green CI run on
Godot 4.3 (Linux, Xvfb, Mesa llvmpipe software GL, 1280×720). They are
verbatim viewport captures (`get_viewport().get_texture().get_image()`),
not mock-ups or painted mockups.

| File | State captured |
|---|---|
| `01_title.png` | Title screen |
| `02_settings.png` | Settings screen (sensitivity, volumes, fullscreen, hints) |
| `03_intro.png` | Intro card |
| `04_entrance_spawn.png` | First gameplay frame in the entrance |
| `05_reader_assignment.png` | Reader: E001 The Assignment |
| `06_reader_blueprint.png` | Reader: E002 Survey Blueprint — First Floor |
| `07_reader_dictaphone.png` | Reader: A1 The Contractor's Message (transcript) |
| `08_journal_connections.png` | Journal → CONNECTIONS tab with pending / filed sections |
| `09_journal_documents.png` | Journal → DOCUMENTS tab |
| `10_journal_audio.png` | Journal → AUDIO RECORDS tab |
| `11_hall.png` | Main hall view from the entrance end |
| `12_photo_1974.png` | Picked-up print: E003 The Hallway, 12 November 1974 |
| `13_wall_markings.png` | Observation note: O1 The Markings on the Hall Wall |
| `14_viewfinder_reposition.png` | Viewfinder: wrong position → REPOSITION hint |
| `15_viewfinder_target.png` | Viewfinder: correct position, subject named |
| `16_compare_hall.png` | Comparison screen: 1974 print vs tonight's exposure |
| `17_compare_deduction.png` | Hall comparison: DEDUCTION CONFIRMED |
| `18_hidden_door_open.png` | The papered-over door split open into Room 17 |
| `19_room17_entered.png` | Player inside Room 17 |
| `20_study.png` | Photography study |
| `21_family_room.png` | Family room, the two portraits on the north wall |
| `22_portrait_four.png` | Observation: E005 Family Portrait — Four Figures |
| `23_contrast_portraits.png` | Comparison screen: four figures vs three |
| `24_journal_contradictions.png` | Journal → CONTRADICTIONS tab (C1 + C2, unresolved) |
| `25_room17.png` | Room 17 workbench / plate camera |
| `26_chapter_complete.png` | Chapter 01 completion card with run statistics |
| `27_pause.png` | Pause menu |

`ci_out/shots/` on the branch holds the same 27 files from the latest CI run; they are
regenerated on every run.

## phase252/ — Phase 2.5.2 before/after

`before/` is CI run `50146437768` (pre-visual environment scripts), `after/` is run
`50148339002`. Same viewpoints, same machine, same resolution (1280x720), captured
by the automated playthrough at fixed player positions — not by hand.

- `entrance`, `main_hall`, `study`, `family`, `room17` — one matched pair each.
- `after/entrance_table`, `after/entrance_door` — the two survey views added in this
  phase; the entrance itself is only visible from these, because the spawn view
  looks through the arch into the hall.
