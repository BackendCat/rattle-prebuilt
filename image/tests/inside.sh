#!/usr/bin/env bash
# Builds a copy of the image's project in another folder, with another number: first a program whose proof holds,
# then one whose claim is false, which has to fail in its proof. On warm, the library must not be checked again.
set -euo pipefail

kind=$1
# Rough bounds, to be tuned on the first real run: the library takes dozens of steps, one small program a handful.
min_cache_hits=30
max_steps_run=15
flags=(--jobs=4 --local_resources=memory=12288)

cp -r /opt/rattle/project "$HOME/work"
cd "$HOME/work"
sed -i 's/7/5/g' src/main.rt
log=$(mktemp)

SECONDS=0
bazel build "${flags[@]}" //... 2>&1 | tee "$log"
echo "proved build: $SECONDS s"

# Bazel's summary line: "INFO: 61 processes: 30 disk cache hit, 5 internal, 26 linux-sandbox." In a container the last is processwrapper-sandbox.
count() { grep -E '^INFO: [0-9]+ processes' "$log" | grep -oE "[0-9]+ $1" | grep -oE '^[0-9]+' || echo 0; }
if [ "$kind" = warm ]; then
  hits=$(count 'disk cache hit') ran=$(count '(linux|processwrapper)-sandbox')
  echo "disk cache hits: $hits, steps run here: $ran"
  [ "$hits" -ge "$min_cache_hits" ] && [ "$ran" -le "$max_steps_run" ] || { echo "FAIL: the library was checked again" >&2; exit 1; }
fi

sed -i 's/^\(    ensures { result [^ ]* \)5/\16/' src/main.rt
if bazel build "${flags[@]}" //... > "$log" 2>&1; then
  echo "FAIL: a false claim was proved" >&2
  exit 1
fi
grep -qE 'Checking the (theorem|typing) of //:program failed' "$log" || { tail -n 30 "$log" >&2; echo "FAIL: it did not fail in its proof" >&2; exit 1; }
echo "ok"
