# trailer-tripwire

Pre-commit gate for AI-default patterns in video trailers. Eldest sibling of `screenshot-tripwire` and `copy-tripwire`. ESM only, Node >= 18. The README has the commands, the exit codes, the thresholds and the known limitations.

Run `bash scripts/check.sh` before you call a change done. It runs `npm ci` first when the lockfile changed. CI runs the same script on Node 18, 20 and 22, on Ubuntu and Windows.

## ffmpeg
- `npm ci` downloads the ffmpeg binary from GitHub releases in an install script. It fails when GitHub can't be reached, and with `--ignore-scripts` it leaves you without ffmpeg. Set `FFMPEG_BIN` to the path of an installed ffmpeg and nothing is downloaded.
- The tests run real ffmpeg. A fresh clone generates small clips. If `demo/bad-trailer.mp4` is on disk (gitignored), they audit that real trailer instead, at 30 seconds or more per audit, so a slow run is normal there.
- Never spawn a bare program name. `git`, `ffprobe` and `yt-dlp` go through `resolveBin()` (`src/resolve-bin.mjs`), because Windows looks in the current directory before PATH and a repo could ship its own `git.exe`.
- Never write an unchecked value into a filtergraph string, because a filtergraph can write files and open URLs. The scene threshold comes from a CLI flag or from a reference profile, which is shared JSON, so it goes through `sceneThresholdProblem()`. The other numbers go through `assertFiniteNumber()`.

## Hook contract
All three tripwires write to one pre-commit file, so a change here can break the other two.
- `src/hook-compose.mjs` is byte for byte the same file as `lib/hook-compose.mjs` in the other two repos (pure functions, no fs). Change it here and copy it to both, so the copies stay identical. `src/install-hooks.mjs` is this repo's own thin wrapper.
- Hook file: `git rev-parse --git-path hooks` + `/pre-commit`, which honours core.hooksPath and linked worktrees.
- Own block: `# trailer-tripwire:v1` / `npx --no -- trailer-tripwire check [--dir <dir>] || exit $?` / `# trailer-tripwire:v1 end`. Reinstall rewrites only that block. The marker lines are the public contract, so their wording never changes.
- Siblings' blocks and hand-written lines are never changed, because they aren't ours. Old generated hooks migrate to one block per gate (screenshot, trailer, copy). An unrelated hook is refused untouched.

## What `check` reads
Staged blobs (index content, not the working tree), from the repo root, in the directory `--dir` names or everywhere without it. It fails closed: a video that couldn't be audited, for whatever reason, blocks the commit, because a gate that skips what it can't read looks like a pass.

## Thresholds
- Calibrated on corporate launch films (Google Canvas, Gemini era, NVIDIA OpenClaw). Action, music-video and art-film styles misfire. Those need a fork with its own numbers, so don't tighten the ones in main.
- `demo/google-canvas.profile.json` must raise no CRITICAL on its own recorded numbers. It sits close to both limits: its fade share is exactly 40% and its RMS stdev is 3.11 dB.
- The known limitations in the README are accepted. Don't "fix" them.
