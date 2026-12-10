# UPS Buddies — v1.5.0

**Historical development beta documentation.** For current features and requirements, see the [README](README.md), [Quick Install guide](UPS-Buddies-Quick-Install.md), or [NUT user guide](UPS-Buddies-NUT-Guide.md). Optional NUT support was added in v1.6.1.

For NUT in v1.6.1 and later, configure any credentials, TLS certificates, and certificate verification through your installed `upsc` client, as supported by its version. Use a trusted LAN or VPN for remote monitoring. [NUT client configuration](https://networkupstools.org/docs/man/nutauth.conf.html)

**Development beta · kT Apps · https://ktapps.app/**

Native KDE Plasma 6 desktop widget for USB UPS devices recognized by UPower, with extended telemetry for the APC Back-UPS BGM2200B-GR (2200 VA / 1320 W). The previous v1.4.x baseline was tested on Kubuntu 26.04, Plasma 6.6.7, Wayland and UPower 1.91.1. Live load percentage verified against the UPS display while playing Overwatch; successful full reboot of v1.4.1 confirmed by the user. The v1.4.2 colour changes were verified during charging and discharging; a separate v1.4.2 reboot test has not been reported.

## Features

- Battery charge, charging state, power source, communication and warning status.
- UPower low/critical/shutdown thresholds and effective critical action.
- Live UPS load percentage, estimated watts, colour-coded load bar and rated output.
- Input voltage, battery voltage and UPS-reported remaining runtime.
- Configurable polling (1–60 seconds, default 5); stale timeout is the greater of 15 seconds or three refresh intervals.
- Automatic USB device detection; no fixed hidraw device number.
- Compact Qt Quick interface, without explicit Kirigami or Plasma Components imports or Canvas.
- No NUT, no additional Python libraries, no root privileges during normal operation.

KDE Power Management and UPower handle shutdown independently of the widget. The widget is a monitor, not a shutdown controller. Its Python helper opens the HID device read-only and uses GET_FEATURE queries, never SET_FEATURE. The udev rule grants device access, not an enforced read-only security boundary.

## Requirements

KDE Plasma 6, Qt Quick, Plasma5Support executable data engine, UPower, Python 3, coreutils, udev and kpackagetool6. On Kubuntu the desktop normally supplies these. For missing utilities and optional isolated preview:

```bash
sudo apt install upower python3 coreutils unzip kpackagetool6 plasma5support
sudo apt install plasma-sdk acl
```

`plasma-sdk` provides plasmoidviewer; `acl` provides getfacl. Package availability can vary with Kubuntu version. Connect the UPS USB communication cable and verify `upower -d` shows the UPS. No changes to UPower policy are required for installation.

## Installation

Place `ups-buddies-v1.5.0.plasmoid` and `70-ups-buddies.rules` in `~/My Scripts/UPS/`. The rule is also included inside the package.

### 1. Optional APC extended telemetry permissions

Skip this step for basic UPower monitoring. If the identical old rule is already installed, reuse it rather than installing a duplicate. The exact supplied rule is:

```udev
SUBSYSTEM=="hidraw", ATTRS{idVendor}=="051d", ATTRS{idProduct}=="0002", TAG+="uaccess"
```

It grants the active local desktop user access to matching APC UPS HID devices. It does not grant access to all users. Install and apply it:

```bash
sudo install -m 644 "$HOME/My Scripts/UPS/70-ups-buddies.rules" \
  /etc/udev/rules.d/70-ups-buddies.rules
sudo udevadm control --reload-rules
for dev in /sys/class/hidraw/hidraw*; do
    if grep -qi '0000051D:00000002' "$dev/device/uevent"; then
        sudo udevadm trigger --action=add "$dev"
    fi
done
sudo udevadm settle
```

If access is still denied, disconnect and reconnect **only the USB communication cable**, not mains or UPS output power. Do not use chmod 666 or run Plasma as root. The HID number may change on reconnect or reboot.

### 2. Test the helper and preview (recommended)

```bash
mkdir -p "$HOME/My Scripts/UPS/Test-v1.5.0"
unzip -o "$HOME/My Scripts/UPS/ups-buddies-v1.5.0.plasmoid" \
  -d "$HOME/My Scripts/UPS/Test-v1.5.0"
python3 "$HOME/My Scripts/UPS/Test-v1.5.0/contents/scripts/read-ups.py"
```

Example output (raw values):

```json
{"load": 10, "rated": 1320, "input": 234, "battery": 2640, "runtime": 678}
```

Run without sudo. If permission denied, inspect the matching device with `getfacl /dev/hidraw0` (replace 0 with the detected number); the active desktop user should have access.

```bash
plasmoidviewer \
  --applet "$HOME/My Scripts/UPS/Test-v1.5.0" \
  --formfactor planar --location desktop --size 320x500
```

Check readings and refresh for a few minutes. Isolated preview is useful but does not guarantee desktop stability.

### 3. Back up and install

```bash
cp -a ~/.config/plasma-org.kde.plasma.desktop-appletsrc \
  "$HOME/My Scripts/UPS/plasma-desktop-before-v1.5.0.bak"
kpackagetool6 --type Plasma/Applet \
  --install "$HOME/My Scripts/UPS/ups-buddies-v1.5.0.plasmoid"
```

This is a new plugin ID. Remove the old widget instance before adding UPS Buddies; the old package can remain installed as a fallback. Use `--upgrade` only for subsequent UPS Buddies versions.

Right-click the desktop, enter Edit Mode / Add Widgets, search for **UPS Buddies**, and drag it onto the desktop. The old My UPS Monitor instance is not migrated. Restart Plasma if needed:

```bash
systemctl --user restart plasma-plasmashell.service
```

Resize vertically if KDE retains the previous widget height. Reboot and confirm both battery and HID readings continue working.

## Widget configuration and battery colours

Right-click UPS Buddies and choose Configure. Defaults: Low 40%, Critical 20%, Action reference 10%, both visibility switches enabled, refresh 5 seconds. The action reference is informational only; it does not trigger shutdown or change the actual UPower policy. Invalid threshold ordering falls back to default visual colours. KDE stores settings per instance. Hide output load to stop HID polling; UPower polling continues. Hide power policy to remove the four actual system policy rows. Layout minimum/preferred height follows visible content; Plasma may retain manually assigned desktop geometry. The actual UPower warning state remains independent of visual thresholds.

This beta has not yet been tested in Plasma. Preview before installation; verify Apply, Defaults, both visibility switches, refresh changes, reboot and USB reconnect. Other UPS models have not been tested.


The battery percentage, icon and progress bar follow the widget’s configured visual thresholds, whether charging or discharging.

| Battery charge (current configuration) | Colour |
|---|---|
| Above 40% | Green |
| Above 20% through 40% | Orange |
| 20% or below | Red |

The Warning field independently displays the actual UPower warning state.

| Warning | Colour |
|---|---|
| None | Green |
| Discharging / Low | Orange |
| Critical / Action | Red |
| Unknown / unavailable | Neutral |

Verified on v1.4.2: 21% charging (orange, None green), 17% charging (red, None green), and 18% discharging (red, Critical red). A low charge while charging does not necessarily produce a UPower warning.

## Optional power protection configuration

The following is the tested user's configuration, not an installation requirement. In KDE Power Management, set low battery to 40%, critical battery to 20%, and critical action to Shut Down. The KDE automatic shutdown was successfully tested by the user.

To align the displayed UPower thresholds, while retaining a lower fallback action threshold, back up and edit the configuration while on mains power:

```bash
sudo cp -a /etc/UPower/UPower.conf /etc/UPower/UPower.conf.bak
sudo nano /etc/UPower/UPower.conf
```

Update the existing entries in the `[UPower]` section (do not duplicate them):

```ini
UsePercentageForPolicy=true
PercentageLow=40.0
PercentageCritical=20.0
PercentageAction=10.0
CriticalPowerAction=PowerOff
```

```bash
sudo systemctl restart upower.service
upower -d
```

The widget should refresh the displayed thresholds automatically. The 10% shutdown threshold shown in the widget refers to UPower, not KDE's primary 20% shutdown setting. The independent UPower fallback at 10% has not been tested; do not assume it is guaranteed. Runtime estimates and battery condition may limit the available shutdown time.

## Plasma crash recovery

Versions 1.1 and 1.2 previously caused native plasmashell crash loops. Version 1.3 removed explicit theme/component dependencies and was stable; v1.4.1 also passed reboot testing. The precise underlying crash cause was not conclusively established.

If Plasma repeatedly crashes or the desktop is inaccessible:

1. Press **Ctrl+Alt+F3** to enter a TTY and log in as your normal user.
2. Stop Plasma and move the widget package out of its installed directory:

```bash
systemctl --user stop plasma-plasmashell.service
mkdir -p "$HOME/plasma-widget-backup"
mv "$HOME/.local/share/plasma/plasmoids/com.ktapps.upsbuddies" \
   "$HOME/plasma-widget-backup/com.ktapps.upsbuddies-$(date +%Y%m%d-%H%M%S)"
sudo reboot
```

This preserves the widget files and does not change UPower or delete desktop configuration. If the source directory is absent, skip the move. After login remove any broken widget placeholder. Retain the backup for debugging. Do not reinstall the crashing version until the cause is understood.

To collect logs after recovery:

```bash
journalctl --user -u plasma-plasmashell.service -b -1 --no-pager > ~/plasma-crash.log
coredumpctl list plasmashell
```

Use `-b` instead of `-b -1` for the current boot. Previous boot logs require persistent journal storage.

### Roll back to the previous stable widget

Remove UPS Buddies from the desktop and run:

```bash
kpackagetool6 --type Plasma/Applet --remove com.ktapps.upsbuddies
```

Re-add My UPS Monitor v1.4.2 if still installed, or install its original package using `kpackagetool6 --type Plasma/Applet --install`. Its ID is `com.cafeine.myupsmonitor`.

## Measurement details and limitations

| Measurement | HID report | Conversion |
|---|---|---|
| Load | 0x50 | Whole percent |
| Rated output | 0x52 | Watts |
| Input voltage | 0x31 | Volts |
| Battery voltage | 0x26 | Raw / 100 volts |
| Runtime | 0x0F | Seconds |

Estimated watts = rated watts × load percentage / 100. At 1320 W, each percentage point represents 13.2 W assuming load is relative to rated active power. The physical display comparison verified percentage, not exact watts. Runtime is an estimate from the UPS and changes with charge and load. Load colours: green below 50%, yellow 50–74%, orange 75–89%, red 90% and above.

The helper supports one matching BGM2200B-GR device; other models or multiple devices are not supported. HID failure does not disable UPower monitoring. Actual shutdown thresholds are configured separately in KDE and UPower; the widget only displays them. KDE automatic shutdown during an outage was separately tested successfully by the user; the UPower fallback remains untested.

## Uninstall

Remove the desktop widget in Edit Mode, then:

```bash
kpackagetool6 --type Plasma/Applet --remove com.ktapps.upsbuddies
sudo rm /etc/udev/rules.d/70-ups-buddies.rules
sudo udevadm control --reload-rules
```

Reconnect only the USB cable to recreate device permissions, or reboot. Remove the rule only if no other software relies on it. UPower remains installed and unchanged.

## Release history

- **1.5.0 beta:** Rebrand, new plugin ID, native settings, configurable polling and optional sections. Generic model label; existing model-specific HID helper unchanged. Runtime testing pending.

- **1.4.2:** Battery red colour now follows the critical threshold instead of the action threshold. Warning text follows the actual UPower warning state. Verified during charging and discharging; telemetry and layout unchanged.

- **1.4.1:** Compact footer; content-driven preferred height; unchanged telemetry. Verified against physical load display during gaming and after reboot.
- **1.4:** Added direct HID telemetry, estimated watts, load bar, voltage and runtime, USB permission rule and independent polling.
- **1.3:** Stable minimal Qt Quick implementation, refresh fix and stale detection.
- **1.1–1.2:** Visual and refresh improvements; superseded due to Plasma crash loops.
- **1.0:** Initial UPower-only monitor.

License: MIT (as declared in package metadata).
