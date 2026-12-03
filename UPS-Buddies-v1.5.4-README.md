# UPS Buddies v1.5.4 — experimental generic HID beta

kT Apps · https://ktapps.app/

Basic monitoring uses UPower. Optional electrical telemetry discovers standard HID UPS feature fields through the USB interface associated with UPower. No model or vendor whitelist. Unknown units, unsupported fields and ambiguous interfaces fall back to basic monitoring. Only GET_FEATURE requests are used. Estimated watts are load percentage times rated watts, not measured consumption.

## Install / upgrade

Requires Plasma 6, UPower, Python 3; optional setup requires Konsole, sudo and udev. Upgrade using `kpackagetool6 --type Plasma/Applet --upgrade /path/to/ups-buddies-v1.5.4.plasmoid` and `systemctl --user restart plasma-plasmashell.service`.

## Permissions

Use Hardware settings or the setup button. Review the generated vendor/product/interface rule before confirming. Reconnect only the USB communication cable when prompted and press Enter. Removal deletes only the UPS Buddies rule; other rules can retain access. The rule grants active desktop user device access, not enforced read-only access. No shutdown policies are changed.

Manual check: `python3 ~/.local/share/plasma/plasmoids/com.ktapps.upsbuddies/contents/scripts/read-ups.py`.

Manual setup: `bash ~/.local/share/plasma/plasmoids/com.ktapps.upsbuddies/contents/scripts/setup-usb-permissions.sh install` (or `remove`, `check`).

## Recovery

If Plasma fails, switch to Ctrl+Alt+F3, log in, run `systemctl --user stop plasma-plasmashell.service`, then `mkdir -p ~/plasma-widget-backup` and `mv ~/.local/share/plasma/plasmoids/com.ktapps.upsbuddies ~/plasma-widget-backup/`, then reboot. Reinstall the previous working package if necessary.

## Limitations

Experimental parser supports selected standard feature usages and units, not every HID descriptor or device. Single UPS only. No live hardware or Plasma runtime validation performed for v1.5.4; discovery and guided setup were verified on one UPS in v1.5.3. Permission rule application requires testing on target distribution. Automatic desktop container shrinking remains unchanged. Synthetic parser and response decoding tests are included; not a full hardware test suite.

## v1.5.4 changes

Accept short feature responses when the requested field is fully present, retaining descriptor-derived request sizes and offsets. Reject wrong report IDs and truncated fields. Permit wider voltage fields with an inherited 255 logical maximum, subject to physical bounds. Report available when all discovered capabilities are read, even if fewer than five exist. No UI, permission or geometry changes. Existing permissions need not be reinstalled.
