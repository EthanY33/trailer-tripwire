# Review instructions

Failure in this repo means a bad trailer passes as clean, or the installer damages a pre-commit hook somebody already had. That's always Important.

- A claim about behavior needs a file and a line as evidence.
- If a bug is part of a pattern, say so, so every case gets fixed.
- When `src/hook-compose.mjs` changes, check that copy-tripwire and screenshot-tripwire get the same change. The three copies have to stay identical.
- When `src/check-staged.mjs` or `bin/cli.mjs` changes, check that a staged video that couldn't be audited still blocks the commit. Accents in a file name, a `git mv`, a corrupt file, a missing ffmpeg and a killed ffmpeg have all slipped through before.
- When a value goes into an ffmpeg filtergraph or a new program gets started, check that the value is validated as a number and that the program comes from `resolveBin()`. Without that, a shared profile could make ffmpeg write files, and a repo could get its own `git.exe` run.
- When a threshold or a measurement changes, check that `demo/google-canvas.profile.json` still raises no CRITICAL and that the table in the README says what the code does.
- A change that makes a test, `scripts/check.sh`, the Stop hook or a workflow less strict is Important, even when CI is green.
- Skip lockfiles, generated files and anything CI already checks.
- Style and naming are a Nit. Report five of those at most.
