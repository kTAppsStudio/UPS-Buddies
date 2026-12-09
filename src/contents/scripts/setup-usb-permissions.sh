#!/usr/bin/env bash
set -euo pipefail
helper="$(dirname "$0")/read-ups.py"
target=/etc/udev/rules.d/70-ups-buddies.rules
case "${1:-check}" in
check) python3 "$helper" --check; exit;;
install) rule=$(python3 "$helper" --rule); printf 'Proposed rule:\n%s\n' "$rule";;
remove) echo "Remove $target only";;
*) exit 2;;
esac
read -r -p 'Continue? [y/N] ' answer
[[ $answer == y || $answer == Y ]] || exit 0
if [[ $1 == install ]]; then
  printf '%s\n' "$rule" | sudo tee "$target" >/dev/null
else
  sudo rm -f -- "$target"
  [[ ! -e $target ]] || exit 1
fi
sudo udevadm control --reload-rules
printf 'Reconnect only the UPS USB communication cable, then press Enter. Other rules may still grant access.\n'
read -r
udevadm settle
python3 "$helper" --check
