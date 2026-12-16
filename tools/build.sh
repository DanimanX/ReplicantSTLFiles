#!/usr/bin/env bash
# Build every ReplicantSTLFiles project: export STLs from the OpenSCAD
# sources, validate them, and optionally re-render the 3D previews.
#
# Usage:
#   tools/build.sh                 # export + validate all projects
#   tools/build.sh --renders       # also re-render previews with Blender
#   tools/build.sh rack-t8-nts3-fm1  # only one project
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

DO_RENDERS=0
PROJECTS=()
for arg in "$@"; do
    case "$arg" in
        --renders) DO_RENDERS=1 ;;
        -h|--help)
            sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
            exit 0 ;;
        *) PROJECTS+=("$arg") ;;
    esac
done

if [ ${#PROJECTS[@]} -eq 0 ]; then
    for d in */src/rack.scad */src/dock.scad */src/*.scad; do
        [ -e "$d" ] || continue
        PROJECTS+=("$(dirname "$(dirname "$d")")")
    done
    # unique, keep order
    mapfile -t PROJECTS < <(printf '%s\n' "${PROJECTS[@]}" | awk '!seen[$0]++')
fi

command -v openscad >/dev/null || { echo "openscad not found in PATH" >&2; exit 1; }

for proj in "${PROJECTS[@]}"; do
    scad="src/rack.scad"
    [ -f "$proj/$scad" ] || scad="src/dock.scad"
    [ -f "$proj/$scad" ] || { echo "!! $proj: missing src/rack.scad"; continue; }
    mkdir -p "$proj/stl"
    echo "== $proj"
    parts="t8 fm1 bay cradle_nts3 cradle_rg34xx"
    if grep -q 'part == "leg"' "$proj/$scad"; then parts="$parts leg"; fi
    for part in $parts; do
        echo "   exporting $part.stl"
        openscad -D "part=\"$part\"" -o "$proj/stl/$part.stl" "$proj/$scad" >/dev/null
    done
done

if [ -f tools/check_stl.py ]; then
    echo "== validating STLs"
    python3 tools/check_stl.py
fi

if [ "$DO_RENDERS" = "1" ]; then
    command -v blender >/dev/null || { echo "blender not found in PATH" >&2; exit 1; }
    shim=""
    if [ -f tools/sycl_shim.so ]; then
        shim="LD_PRELOAD=$ROOT/tools/sycl_shim.so"
    fi
    echo "== rendering previews"
    # shellcheck disable=SC2086
    env $shim blender -b --factory-startup -P tools/render_rack.py -- --samples 96 \
        | grep -E 'RENDERED|Error|Traceback' || true
fi
