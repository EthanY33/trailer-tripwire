#!/bin/bash
# Every check a change has to pass before it can merge. CI runs this on each PR,
# and .claude/hooks/on-stop.sh runs it whenever Claude finishes a turn in a cloud
# session, so keep it fast.
cd "$(dirname "$0")/.." || exit 1

failed=()
check() {
  echo "== $1"
  "${@:2}" || failed+=("$1")
}

# Installs only when the lockfile changed since the last install. This downloads
# ffmpeg from GitHub, unless FFMPEG_BIN is the path of one that's installed.
[ node_modules/.package-lock.json -nt package-lock.json ] || check "npm ci" npm ci

# The Stop hook shows Claude the last 80 lines. So the tests don't run after a
# failed install, which would push npm's error out of view, and the spec reporter
# lists their failures at the end.
[ ${#failed[@]} -gt 0 ] || check "tests" node --test --test-reporter=spec test/*.test.mjs

echo
if [ ${#failed[@]} -gt 0 ]; then
  echo "FAILED:"
  printf '  %s\n' "${failed[@]}"
  exit 1
fi
echo "All checks passed."
