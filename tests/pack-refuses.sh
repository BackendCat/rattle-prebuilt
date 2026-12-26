#!/usr/bin/env bash
cd "$(dirname "$0")/.." || exit 1
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT
cp -r scripts "$work/"
cd "$work"
git init -q src
echo text >src/text
git -C src add text
git -C src -c user.name=Test -c user.email=test@example.invalid commit -qm text
echo compiler >compiled
printf 'commit=%s\ncompiler_sha256=%s\n' "$(git -C src rev-parse HEAD)" "$(sha256sum compiled|cut -d' ' -f1)" >upstream.lock
file=rattle-$(git -C src rev-parse --short=9 HEAD)-linux-x86_64.tar.zst
mkdir out
echo original > "out/$file"
if "$PWD/scripts/pack.sh" src compiled out; then exit 1; fi
wc -c "out/$file"
grep -qx original "out/$file"
"$PWD/scripts/pack.sh" src compiled 'empty folder'
(cd 'empty folder'; sha256sum -c SHA256SUMS)
mkdir sums
echo mine >sums/SHA256SUMS
if "$PWD/scripts/pack.sh" src compiled "$PWD/sums"; then exit 1; fi
grep -qx mine sums/SHA256SUMS
test ! -e "sums/$file"
mkdir links
ln -s ../missing "links/$file"
if "$PWD/scripts/pack.sh" src compiled links; then exit 1; fi
test -L "links/$file"
test ! -e missing
