---
name: verify
description: Check a trailer-tripwire change by running the real CLI and the real pre-commit hook on generated videos. Use after changing bin/ or src/, before committing.
---

`bash scripts/check.sh` runs the unit tests. This is the other half: use the tool the way a project that installed it does, and read what it prints. It needs Node 18 or newer, git and the npm registry. `npm ci` also downloads ffmpeg from GitHub, unless `FFMPEG_BIN` is the path of one that's installed. No accounts.

## Set up a project that uses it

From the repo root:

```bash
[ -d node_modules ] || npm ci
REPO=$PWD
rm -rf /tmp/tt-verify && mkdir /tmp/tt-verify && cd /tmp/tt-verify || exit 1
git init -q . && git config user.email test@example.com && git config user.name test && git config commit.gpgsign false
npm init -y > /dev/null && npm install --silent "$REPO"
echo 'node_modules/' > .gitignore
mkdir -p brand/trailers
cat > video.sh <<'EOF'
# bash video.sh <file> <seconds of black after each color> <volume over time>
# Six colors of 1.6 seconds each at 1080p, over a steady tone.
ffmpeg=$(node -p 'require("./node_modules/trailer-tripwire/node_modules/ffmpeg-static")')
for color in white red green yellow cyan magenta; do
  graph+="color=$color:s=1920x1080:r=25:d=1.6,tpad=stop_duration=$2[$color];"
  slides+="[$color]"
done
"$ffmpeg" -loglevel error -y -filter_complex "$graph$slides concat=n=6[v];sine=220:d=20,volume='$3':eval=frame[a]" \
  -map '[v]' -map '[a]' -shortest -c:v libx264 -preset ultrafast -pix_fmt yuv420p "$1"
EOF
bash video.sh brand/trailers/good.mp4 0 'if(lt(mod(t,2),1),0.05,1)'
bash video.sh brand/trailers/bad.mp4 0.6 1
```

`npm install` links to the repo, so later edits there show up here without installing again. Every block below starts with its own `cd`, because a new Bash call starts in the repo again.

## Go through the part you changed

**Ingest and audit** (`src/ingest.mjs`, `src/audit.mjs`, `src/video-analysis.mjs`)

```bash
cd /tmp/tt-verify/brand/trailers || exit 1
npx --no -- trailer-tripwire ingest good.mp4 --name good --out ../../refs; echo "exit $?"
npx --no -- trailer-tripwire audit good.mp4; echo "exit $?"
npx --no -- trailer-tripwire audit bad.mp4 --ref ../../refs/good.profile.json; echo "exit $?"
```

The good file cuts straight from color to color and its sound goes up and down: exit 0. The bad one fades to black between the colors over a flat tone: exit 2 with `fade-to-black` and `audio-flat` as CRITICAL, and a WARN for each against the reference. If you added or changed a check, make one video that should trip it and one close to it that should not, and run both.

Ingesting a YouTube link needs `yt-dlp` and youtube.com, and a cloud session has neither by default. If you changed `src/yt-download.mjs`, say that this part wasn't tried.

**Hook** (`src/check-staged.mjs`, `src/install-hooks.mjs`, `src/hook-compose.mjs`)

```bash
cd /tmp/tt-verify || exit 1
npx --no -- trailer-tripwire install-hooks --dir brand/trailers; cat .git/hooks/pre-commit
git add .gitignore package.json brand/trailers/good.mp4 && git commit -qm good; echo "exit $?"
git add brand/trailers/bad.mp4 && git commit -qm bad; echo "exit $?"
git log --oneline
```

The first commit goes through. The second is blocked with exit 1, and the log still shows only `good`.

## Try something that should fail

```bash
cd /tmp/tt-verify || exit 1
npx --no -- trailer-tripwire ingest brand/trailers/good.mp4 --threshold abc --out typo; echo "exit $?"; ls typo
mkdir -p brand/cut && head -c 20000 brand/trailers/good.mp4 > brand/cut/cut_off.mp4 && git add brand/cut
npx --no -- trailer-tripwire check --dir brand/cut; echo "exit $?"
printf '#!/bin/sh\necho mine\n' > .git/hooks/pre-commit
npx --no -- trailer-tripwire install-hooks; echo "exit $?"; cat .git/hooks/pre-commit
```

The mistyped threshold exits 2 and writes nothing. The cut-off video can't be audited, so the check exits 2 and doesn't pass it. The unrelated hook is refused with exit 1 and is still the same two lines.

Show the commands you ran with their output and exit codes, then `rm -rf /tmp/tt-verify`.
