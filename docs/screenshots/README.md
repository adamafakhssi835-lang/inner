# Screenshots — real captures from the automated playthrough

These 20 PNGs were written by the end-to-end test
(`tests/e2e_playthrough.tscn`) during its last fully green CI run on
Godot 4.3 (Linux, Xvfb, Mesa llvmpipe software GL, 1280×720). They are
verbatim viewport captures (`get_viewport().get_texture().get_image()`),
not mock-ups or painted mockups.

| File | State captured |
|---|---|
| `01_title.png` | Title screen |
| `02_intro.png` | Intro card, line 1 of 4 |
| `03_spawn_view.png` | First frame of gameplay from the spawn point (facing the desk) |
| `04_prompt_desk.png` | Crosshair on the writing desk with the interaction prompt |
| `06_door_locked.png` | Locked study door explaining itself |
| `07_reader_notice.png` | Reader: Notice of Demolition |
| `10_reader_recording.png` | Reader: Reel 4 transcript (fully revealed) |
| `11_viewfinder.png` | Photography mode framing the study corner |
| `13_viewfinder_portrait.png` | Photography mode framing the framed portrait |
| `14_journal_evidence.png` | Journal → EVIDENCE tab with pending (NEW) and filed sections |
| `16_journal_documents.png` | Journal → DOCUMENTS tab, ledger open |
| `18_comparison_open.png` | Comparison screen, chair puzzle, nothing ticked yet |
| `19_comparison_wrong.png` | Wrong detail ticked → NOT PROVEN verdict |
| `21_comparison_solved.png` | Deduction confirmed (chair orientation) |
| `23_portrait_changed.png` | The framed portrait after the environmental change (three figures) |
| `24_comparison_solved_read.png` | Comparison screen re-read after solving (verdict visible) |
| `27_comparison_portrait.png` | Second comparison: The Missing Figure — solved |
| `28_door_unlocked_prompt.png` | Unlocked door prompt |
| `29_door_open.png` | The door open onto the corridor |
| `30_ending.png` | Ending card with run statistics |

The remaining 10 screenshots of the run (`05_focus_note`, `08_archive_print_note`,
`09_reader_letter`, `12_capture_flash`, `15_journal_photographs`,
`17_journal_evidence_filed`, `20_comparison_ruled_out`, `22_comparison_ticking`,
`25_portrait_changed`, `26_portrait_note`) stay in the CI output directory and are
regenerated on every run.
