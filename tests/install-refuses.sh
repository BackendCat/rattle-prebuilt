#!/usr/bin/env bash
# Checks scripts/install.sh on a tiny archive: the right hash installs, a changed byte and a wrong hash are refused.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT

mkdir "$work/src"
printf 'payload\n' > "$work/src/file"
tar --create --directory="$work/src" file | zstd -q -o "$work/good.tar.zst"
expected=$(sha256sum "$work/good.tar.zst" | cut -d' ' -f1)

"$here/scripts/install.sh" "$expected" "$work/good.tar.zst" "$work/ok" >/dev/null
[ "$(cat "$work/ok/file")" = payload ] || { echo "FAIL: good archive not unpacked" >&2; exit 1; }

cp "$work/good.tar.zst" "$work/bad.tar.zst"
printf '\x7f' | dd of="$work/bad.tar.zst" bs=1 seek=10 conv=notrunc status=none
if "$here/scripts/install.sh" "$expected" "$work/bad.tar.zst" "$work/refused" 2>/dev/null; then
  echo "FAIL: changed byte was accepted" >&2; exit 1
fi
[ ! -e "$work/refused" ] || { echo "FAIL: refused archive was unpacked" >&2; exit 1; }

if "$here/scripts/install.sh" "$(printf '0%.0s' {1..64})" "$work/good.tar.zst" "$work/refused" 2>/dev/null; then
  echo "FAIL: wrong hash was accepted" >&2; exit 1
fi
mkdir "$work/empty path"
"$here/scripts/install.sh" "$expected" "$work/good.tar.zst" "$work/empty path" >/dev/null
test "$(cat "$work/empty path/file")" = payload

for entry in file .local; do
  dest="$work/occupied-$entry"
  mkdir "$dest"
  printf 'mine\n' > "$dest/$entry"
  if "$here/scripts/install.sh" "$expected" "$work/good.tar.zst" "$dest" 2>"$work/log"; then
    echo "FAIL: installed over $entry" >&2
    exit 1
  fi
  grep -q 'empty directory' "$work/log"
  test "$(cat "$dest/$entry")" = mine
  test "$entry" = file || test ! -e "$dest/file"
done
echo "ok"
