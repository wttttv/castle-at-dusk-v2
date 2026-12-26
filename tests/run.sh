#!/bin/sh
# Run from any directory. Headless Godot does not touch the player's save slot.
set -eu
cd "$(dirname "$0")/.."
log=$(mktemp "${TMPDIR:-/tmp}/dusk-check.XXXXXX")
trap 'rm -f "$log"' EXIT
trap 'exit 1' HUP INT TERM

check_godot() {
    # A GDScript error can leave Godot's exit code at zero.
    if ! godot --headless "$@" >"$log" 2>&1 || grep -Ei 'error:|warning:|fail:' "$log" >/dev/null; then
        tail -n 40 "$log" >&2
        exit 1
    fi
}

check_godot --editor --import
count=0
for test in tests/*.gd; do
    printf '%s  ' "$test"
    check_godot --fixed-fps 60 --quit-after 75000 --script "res://$test"
    if ! grep -q ' passed:' "$log"; then
        echo 'Missing completion marker' >&2
        tail -n 15 "$log" >&2
        exit 1
    fi
    tail -n 1 "$log"
    count=$((count + 1))
done
printf 'Passed %d tests.\n' "$count"
