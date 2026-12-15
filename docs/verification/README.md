# Verification snapshot

Verbatim copies of the CI output from the final fully green run
(GitHub Actions run 49658083631 on branch `arena/05311c1c-inner`,
Godot 4.3.stable.official.77dcf97d8, ubuntu-22.04 runner, Xvfb + Mesa llvmpipe).

| File | Contents |
|---|---|
| `version.log` | `godot --version` output |
| `parse_check.log` | gdtoolkit static parse check over all `.gd` files |
| `e2e.log` | complete stdout/stderr of the end-to-end playthrough |
| `e2e_results.txt` | one line per check + summary line written by the test itself |
| `e2e_exit.log` | process exit code of the e2e run (0 = pass) |
| `boot.log` | normal boot of the main scene, headless of gameplay (`--quit-after 240`) |
| `boot_exit.log` | exit code of the boot smoke test |

The raw per-run output is also published by CI to `ci_out/` on the branch.
