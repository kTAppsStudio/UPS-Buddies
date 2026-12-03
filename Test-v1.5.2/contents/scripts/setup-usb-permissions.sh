#!/usr/bin/env bash
set -euo pipefail
rule='SUBSYSTEM=="hidraw", ATTRS{idVendor}=="051d", ATTRS{idProduct}=="0002", TAG+="uaccess"'
target=/etc/udev/rules.d/70-ups-buddies.rules
case "${1:-check}" in
check) python3 "$(dirname "$0")/read-ups.py"; exit;;
install|remove) ;;
*) exit 2;;
esac
printf 'UPS Buddies: %s optional APC USB access rule. This does not change shutdown policy.\n' "$1"
read -r -p 'Continue? [y/N] ' answer
[[ $answer == y || $answer == Y ]] || exit 0
if [[ $1 == install ]]; then
  printf '%s\n' "$rule" | sudo tee "$target" >/dev/null
else
  sudo rm -f -- "$target"
fi
sudo udevadm control --reload-rules
for dev in /sys/class/hidraw/hidraw*; do
  if grep -qi '0003:0000051D:00000002' "$dev/device/uevent" 2>/dev/null; then
    sudo udevadm trigger --action=add "$dev"
  fi
done
sudo udevadm settle
printf 'Reconnect only the USB communication cable if needed. Current telemetry status:\n'
python3 "$(dirname "$0")/read-ups.py"
printf 'An older permission rule may still grant access after removal. Close this terminal when finished.\n'
