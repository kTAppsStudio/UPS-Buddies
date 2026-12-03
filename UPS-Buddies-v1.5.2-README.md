# UPS Buddies 1.5.2 — development beta

Your desktop power companion. Developed by kT Apps (https://ktapps.app/). KDE Plasma 6; MIT metadata licence. Single USB UPS recognised by UPower. Extended telemetry verified previously only on APC BGM2200B-GR. This release has not yet been tested in Plasma.

## Install / upgrade

Basic monitoring requires UPower and Plasma5Support executable engine. Optional telemetry needs Python 3; guided permission setup needs Bash, Konsole, sudo and udev. On Kubuntu: `sudo apt install upower python3 coreutils konsole plasma5support kpackagetool6`. Preview with plasma-sdk's plasmoidviewer before desktop installation.

```bash
kpackagetool6 --type Plasma/Applet --upgrade "$HOME/My Scripts/UPS/ups-buddies-v1.5.2.plasmoid"
systemctl --user restart plasma-plasmashell.service
```
Use --install for a new installation; add UPS Buddies in Edit Mode. Plugin ID com.ktapps.upsbuddies unchanged. Keep 1.5.1 for rollback.

## Settings

General: visual thresholds (40/20/10 defaults), power policy visibility, extended telemetry Automatic / Always show / Never show, refresh 1–60 seconds (5 default). Existing hidden output setting migrates to Never show; existing visible setting to Automatic until a mode is selected. Visual thresholds do not control shutdown; actual policy rows are UPower configuration, not KDE shutdown settings. Stale timeout is max(15 seconds, three intervals). Plasma may retain desktop height when hiding sections; resize manually.

Automatic hides unsupported telemetry; known supported hardware retains its section during temporary failures. Never show stops polling; unsupported hardware is periodically checked via sysfs only, without HID queries. Missing battery percentage is shown as unavailable rather than disconnected. UPower device presence is not proof of physical USB communication. Generic UPS compatibility remains unverified on physical hardware.

## Optional USB permissions

Basic monitoring needs no custom rule. On compatible APC hardware with denied access, use the widget's setup button or Configure > Hardware > Install USB permissions. Konsole opens and asks for confirmation before sudo. Check displays the helper status; Remove removes only the new rule. Existing 70-my-ups-monitor.rules may still grant access; do not remove a rule used by other software. Reconnect only the USB communication cable if needed. No automatic elevation, no firmware or power policy changes. The rule grants active local user access to all matching APC 051d:0002 HID devices, not enforced read-only access. The helper uses read-only GET_FEATURE and checks the exact model name.

Manual fallback (from extracted package):
```bash
bash contents/scripts/setup-usb-permissions.sh install
bash contents/scripts/setup-usb-permissions.sh check
bash contents/scripts/setup-usb-permissions.sh remove
```
The script runs as the normal user; only individual system commands use sudo. Review the script before approving. If Konsole is missing use a terminal manually. Setup does not install dependencies. Rule removal may require USB reconnect or reboot to revoke existing ACLs.

## Recovery
If Plasma crashes repeatedly, Ctrl+Alt+F3, log in normally:
```bash
systemctl --user stop plasma-plasmashell.service
mkdir -p ~/plasma-widget-backup
mv ~/.local/share/plasma/plasmoids/com.ktapps.upsbuddies ~/plasma-widget-backup/ups-buddies-$(date +%Y%m%d-%H%M%S)
sudo reboot
```
Remove broken placeholder if necessary. Reinstall known working 1.5.1 using --install if package moved, otherwise --upgrade. No power policy changes required.

## Validation
Run `python3 tests/test_driver.py` in extracted package. Mock tests cover unsupported discovery, permission denial, complete, partial and failed reads. Shell syntax and package XML/JSON checked. Plasma runtime, permission install/removal and other physical UPS models require user testing. KDE Store policy review remains pending. Estimated watts are load percent times rated watts; not direct measurement. Existing APC report IDs and scaling preserved.
