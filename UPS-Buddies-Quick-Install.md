# UPS Buddies quick install

UPS Buddies monitors one USB-connected UPS on KDE Plasma. Version 1.6.0 requires Plasma 6.6 or newer. The owner previously tested on Plasma 6.6.7 with Wayland, Kubuntu 26.04, UPower 1.91.1, and an APC Back-UPS BGM2200B-GR. Other UPS models can provide basic readings if UPower recognises them.

## Install from KDE Store

Enter **Desktop Edit Mode → Add Widgets → Get New Widgets → Download New Plasma Widgets**, search for **UPS Buddies** in **Plasma 6 Monitoring**, and select **Install**. Then search for **UPS Buddies** in **Add Widgets** and drag it onto the desktop. [UPS Buddies on the KDE Store](https://store.kde.org/p/2383824/) · [KDE Plasma Handbook](https://docs.kde.org/stable_kf6/en/plasma-desktop/plasma-desktop/plasma-desktop.pdf)

## Install or upgrade from a local file

In **Add Widgets → Get New Widgets → Install Widget From Local File**, select the downloaded `.plasmoid`. When upgrading, accept replacement if offered. If the graphical installer cannot replace the package, use the commands below with your actual download path, as your desktop user. If an open widget still shows the previous version, save your work and log out and back in.

```bash
kpackagetool6 --type Plasma/Applet --install /path/to/ups-buddies-v1.6.0.plasmoid
# For an existing installation, use --upgrade instead.
```

## Dependencies and troubleshooting

- Basic monitoring needs Plasma 6.6, the desktop's Qt Quick and Plasma5Support runtime, UPower, and GNU `timeout` from coreutils. On Kubuntu 26.04, check with `dpkg -s upower coreutils qml6-module-org-kde-plasma-plasma5support` and install missing packages using your package manager.
- Connect the UPS using its USB data cable. Run `upower -e` to check for a device path containing `/ups_`. If UPower fails to start or lists no UPS, check its service and the USB connection first.
- Extended readings additionally need Python 3 and Linux sysfs/hidraw. Hardware permission checking and rule preview also use Bash. In the **Hardware** tab, choose **Check USB permissions** to distinguish unavailable hardware, denied access, and read errors. If extended data is unsupported, the widget can still show basic UPower readings.
- Plasma's About tab and Add Widgets list use a standard battery icon. The running widget, including the footer, uses the bundled logo throughout ordinary installation. Theme registration is unnecessary.

## Optional USB permissions

Enable this only if you want compatible extended telemetry and the widget reports **USB permission required**. The rule grants the active local desktop user access to the matching USB HID interface. The applet itself opens hidraw read-only and uses GET_FEATURE requests. The operating system's access grant is broader than the helper's read-only use.

### Guided setup and removal

If Extended telemetry shows **USB permission required**, select **Set up USB permissions** in the widget to start the same guided setup as **Hardware → Add USB permissions…**.

In **Configure UPS Buddies → Hardware**, choose **Add USB permissions…** or **Remove USB permissions…**. In Konsole, review the rule, confirm the operation, and authenticate if prompted. Guided actions require Konsole, Bash, sudo, and udev. Add preserves existing rules. Remove accepts a marked UPS Buddies rule in the generated format or an older, single unmarked rule that exactly matches the current UPS. Keep the UPS connected while reviewing and removing an older rule. Other rules require manual review.

After a rule change, reconnect only the UPS **USB data cable**, then select **Check USB permissions** in the widget. Other rules may continue to grant access after removal.

### From Bash

Run these commands as your normal desktop user. The script asks for confirmation before requesting administrator authentication.

```bash
usb_setup="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/com.ktapps.upsbuddies/contents/scripts/setup-usb-permissions.sh"
bash "$usb_setup" rule
bash "$usb_setup" add
# Run this when you want to revoke access:
bash "$usb_setup" remove
```

For manual rule changes, use the rule preview and inspect `/etc/udev/rules.d/70-ups-buddies.rules`. Leave an existing file alone if you cannot verify its origin. To create a new rule manually, use `sudoedit /etc/udev/rules.d/70-ups-buddies.rules` to save the two reviewed lines. To revoke access manually, delete only a rule you can verify was installed for UPS Buddies. Run `sudo udevadm control --reload-rules` after either change, reconnect the USB data cable, and check access again.

The static rule from older project versions was specific to one APC model and is excluded from current packages.

## Uninstall and recover

Remove any verified optional USB rule before or after uninstalling as described above. In desktop edit mode, remove the widget instance, then use the installed widget's uninstall control if available. The terminal equivalent for package removal is `kpackagetool6 --type Plasma/Applet --remove com.ktapps.upsbuddies`.

If Plasma crashes repeatedly at login on a systemd-managed Plasma desktop, use **Ctrl+Alt+F3** to open a text console and log in as the affected desktop user:

```bash
systemctl --user stop plasma-plasmashell.service
backup_dir=$(mktemp -d "$HOME/ups-buddies-recovery.XXXXXX") &&
  mv -- "$HOME/.local/share/plasma/plasmoids/com.ktapps.upsbuddies" "$backup_dir/"
```

Once the move succeeds, run `systemctl --user reset-failed plasma-plasmashell.service` and `systemctl --user start plasma-plasmashell.service`. Return to your graphical session or log in again. On a non-systemd desktop, use your session's equivalent stop and restart controls. To roll back, reinstall a known working package from a local file.

[Report an issue](https://github.com/kTAppsStudio/UPS-Buddies/issues) with your UPS model, Plasma and distribution versions, and the reported status. Remove device serial numbers and other private details before sharing logs.
