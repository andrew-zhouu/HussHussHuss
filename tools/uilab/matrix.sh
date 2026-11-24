#!/usr/bin/env bash
# Runs the UI lab's overlap check for every layout on every device, in whatever profile state the
# game is in (set it first, e.g. `node tools/devlink.js send server scenario late` and
# `node tools/devlink.js send client boosts on`). Prints one line per combination.
#
# usage: bash tools/uilab/matrix.sh [layouts...]   (default: every hybrid layout and Rail)
set -u
cd "$(dirname "$0")/../.."
layouts=("$@")
if [ ${#layouts[@]} -eq 0 ]; then
	layouts=(split shelf inset rail)
fi
devices=(desktop laptop wide console tablet phone phoneSmall)
send() { node tools/devlink.js send "$@" 2>&1; }
for layout in "${layouts[@]}"; do
	send client layout "$layout" > /dev/null
	for device in "${devices[@]}"; do
		send client device "$device" > /dev/null
		result=$(send client overlaps)
		printf '%-6s %-8s %s\n' "$layout" "$device" "$result"
	done
done
send client device off > /dev/null
