#!/bin/bash
# Runs a shot list in the UI lab (the game in a Studio playtest) while a recording is running.
# Each shot is "<name>|<commands>|<seconds to settle>", commands separated by ";", each starting
# with "c" (client: DevTools) or "s" (server: DevService), for example:
#   bash tools/uilab/shots.sh "hud-mid|s scenario mid; c close|1.2" "upgrades|c open upgrades|0.8"
# After a shot's commands and its settle time the lab flashes its corner square once;
# tools/uilab/stills.py turns the recording into one still per flash, in the same order.
cd "$(dirname "$0")/../.."
send() {
  local target=$1; shift
  # "w <seconds>" waits, for example after a teleport before placing the camera.
  if [ "$target" = "w" ]; then sleep "$1"; return; fi
  if [ "$target" = "s" ]; then target=server; else target=client; fi
  # shellcheck disable=SC2086
  node tools/devlink.js send "$target" $@ > /dev/null
}
for shot in "$@"; do
  IFS='|' read -r name commands settle <<< "$shot"
  IFS=';' read -ra parts <<< "$commands"
  for part in "${parts[@]}"; do
    part="${part#"${part%%[![:space:]]*}"}"
    [ -n "$part" ] && send $part
  done
  sleep "${settle:-0.8}"
  node tools/devlink.js send client uisync > /dev/null
  sleep 0.4
  echo "shot: $name"
done
