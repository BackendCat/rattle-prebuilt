#!/usr/bin/env bash
# Downloads (or takes) the archive, refuses it unless its sha256 equals the expected one, then unpacks it.
#
# usage: install.sh EXPECTED_SHA256 ARCHIVE_URL_OR_PATH DEST_DIR
# DEST_DIR must be new or empty. It gets rattle/, antt/ and x86-model/ side by side; the compiler is DEST_DIR/rattle/build/rattle.
set -euo pipefail

[ $# -eq 3 ] || { sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
expected=$1 source=$2 dest=$3
[[ $expected =~ ^[0-9a-f]{64}$ ]] || { echo "FAIL: expected hash is not 64 lowercase hex digits" >&2; exit 2; }

work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
archive=$work/archive.tar.zst

case $source in
  https://*) curl --fail --silent --show-error --location --retry 3 --output "$archive" "$source" ;;
  *) cp "$source" "$archive" ;;
esac

actual=$(sha256sum "$archive" | cut -d' ' -f1)
if [ "$actual" != "$expected" ]; then
  echo "REFUSED: archive sha256 is $actual, the workflow expects $expected" >&2
  exit 1
fi

mkdir -p -- "$dest"
shopt -s dotglob nullglob
entries=("$dest"/*)
if [[ ! -r $dest || ! -x $dest || ${#entries[@]} -ne 0 ]]; then
  echo "REFUSED: choose a new or empty directory. Cannot install into $dest" >&2
  exit 1
fi
zstd -dc --long=27 "$archive" | tar --extract --keep-old-files --no-same-owner --directory="$dest"
echo "installed to $dest"
