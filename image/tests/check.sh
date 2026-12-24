#!/usr/bin/env bash
# Runs inside.sh in a throwaway container of the image. The warm image gets no network.
#
# usage: check.sh IMAGE base|warm
set -euo pipefail

[ $# -eq 2 ] && [[ $2 =~ ^(base|warm)$ ]] || { sed -n '2,4p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
image=$1 kind=$2
here=$(cd "$(dirname "$0")" && pwd)

network=()
[ "$kind" = warm ] && network=(--network none)
docker run --interactive --rm "${network[@]}" "$image" bash -s -- "$kind" < "$here/inside.sh"
