#!/bin/bash
# Runs a list of takes in the animation lab, one after another, while a recording is running.
# Each take is "<camera>|<caption>|<seconds to wait>|<lab command...>", for example:
#   bash tools/lab/take.sh "game|huss, 3 a second|4|stream 3 3" "0 4.2 -13 0 2.5 0 36|crossover|4.4|move 1"
# Every take starts from the same place: on the mark, facing the front, ball in the right hand.
# The lab flashes its sync square when each action starts; tools/lab/cut.py cuts on those.
cd "$(dirname "$0")/../.."
lab() { node tools/devlink.js send client "$@" > /dev/null; }
lab panel off; lab sync on
for take in "$@"; do
  IFS='|' read -r camera caption seconds command <<< "$take"
  # A camera is a preset's name or "x y z lookx looky lookz [fov]": unquoted, so the numbers split.
  # shellcheck disable=SC2086
  lab cam $camera
  lab label "$caption"
  lab home
  sleep 0.6
  # shellcheck disable=SC2086
  lab $command
  sleep "$seconds"
done
lab label ""; lab sync off
