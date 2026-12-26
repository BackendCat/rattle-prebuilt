#!/usr/bin/env bash
# Packs a built compiler and the upstream source it needs into one archive, plus SHA256SUMS.
#
# usage: pack.sh SOURCE_DIR COMPILER OUT_DIR
#   SOURCE_DIR  git checkout of upstream at the commit in upstream.lock, with no changes
#   COMPILER    the built `rattle` executable; its sha256 must equal compiler_sha256 in upstream.lock
#   OUT_DIR     where rattle-<short commit>-linux-x86_64.tar.zst and SHA256SUMS go
#
# Before compression the tar stream has sorted names, fixed times, owners and modes. Source files are copied unchanged.
# shellcheck disable=SC1091,SC2154 # upstream.lock sets commit and compiler_sha256
set -euo pipefail

[ $# -eq 3 ] || { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
source_dir=$1 compiler=$2 out_dir=$3
here=$(cd "$(dirname "$0")/.." && pwd)
source "$here/upstream.lock"

[ "$(git -C "$source_dir" rev-parse HEAD)" = "$commit" ] || { echo "FAIL: $source_dir is not at $commit" >&2; exit 1; }
[ -z "$(git -C "$source_dir" status --porcelain --untracked-files=no)" ] || { echo "FAIL: $source_dir has changes" >&2; exit 1; }

actual=$(sha256sum "$compiler" | cut -d' ' -f1)
[ "$actual" = "$compiler_sha256" ] || { echo "FAIL: compiler is $actual, upstream.lock says $compiler_sha256" >&2; exit 1; }

mkdir -p -- "$out_dir"
out_dir=$(CDPATH= cd -- "$out_dir" && pwd)
name=rattle-${commit:0:9}-linux-x86_64
archive=$out_dir/$name.tar.zst
for path in "$archive" "$out_dir/SHA256SUMS"; do
  if [[ -e $path || -L $path ]]; then
    echo "REFUSED: $path already exists. Choose a new output directory." >&2
    exit 1
  fi
done
stage=$(mktemp -d "$out_dir/.pack.XXXXXX")
trap 'rm -rf "${stage:?}"' EXIT

# The files of the commit and nothing else: a checkout that was built in holds outputs with local paths.
git -C "$source_dir" ls-files -z | LC_ALL=C sort -z > "$stage/files"
# Under this name no entry of the source tree can match the rename below.
cp --reflink=auto "$compiler" "$stage/compiler-binary"
chmod 755 "$stage/compiler-binary"

tar --create --file=- --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=go=rX,u+rw \
    -C "$source_dir" --verbatim-files-from --null --files-from="$stage/files" \
    -C "$stage" --transform='flags=r;s,^compiler-binary$,rattle/build/rattle,' compiler-binary \
  | zstd -q -19 --long=27 -T4 -o "$archive" -f

(cd "$out_dir" && sha256sum "$name.tar.zst" > SHA256SUMS)
echo "wrote $archive"
cat "$out_dir/SHA256SUMS"
