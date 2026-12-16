# Verification — Chapter 01 final run

Verbatim logs from the last fully green GitHub Actions run
(`49819422317`, branch `arena/05311c1c-inner`, Godot 4.3 on Linux with Xvfb + Mesa
llvmpipe software GL, 1280×720).

| File | Contents |
|---|---|
| `version.log` | `godot --version` from the runner |
| `parse_check.log` | `python3 tests/gd_parse_check.py` — checked 41 files, 0 with parse errors |
| `e2e.log` | Full end-to-end playthrough log (`tests/e2e_playthrough.tscn`) |
| `e2e_results.txt` | Machine summary: `checks=129 failed=0` plus one PASS line per check |
| `e2e_exit.log` | `e2e exit code: 0` |
| `boot.log` | Normal boot smoke test (main scene, 240 frames, no script errors) |
| `boot_exit.log` | `boot exit code: 0` |

Screenshots from the same run are in `../screenshots/`; the raw CI output lives in
`ci_out/` on the branch at the commit this folder was refreshed from.
