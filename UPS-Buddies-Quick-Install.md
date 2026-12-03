# UPS Buddies v1.5.4 quick install

## Before you start

Use a KDE Plasma 6 session with UPower and connect one UPS using its USB data cable. Have the [v1.5.4 widget package](ups-buddies-v1.5.4.plasmoid) saved locally, for example in Downloads. If you received a ZIP bundle, extract the `.plasmoid` file from the bundle and select that file in Plasma.

## Check and install dependencies

Run these checks in a terminal as your normal user. `plasmashell --version` should report Plasma 6. `upower -e` should list a device path containing `/ups_` when UPower recognises your connected UPS.

```bash
plasmashell --version
upower -e
command -v timeout
```

On Kubuntu 26.04, the Plasma desktop supplies Qt Quick and the Plasma runtime. Check the other packages used for basic monitoring:

```bash
dpkg -s upower coreutils qml6-module-org-kde-plasma-plasma5support
```

An installed package reports `Status: install ok installed`. If any are missing, install the missing names from this command. `coreutils` supplies `timeout` and is normally already installed. [Ubuntu Plasma5Support package details](https://packages.ubuntu.com/resolute/qml6-module-org-kde-plasma-plasma5support)

```bash
sudo apt install upower coreutils qml6-module-org-kde-plasma-plasma5support
```

Install these additional packages only for the features you need. The package names and install commands below are for Kubuntu 26.04. On other distributions, use the equivalent packages from your distribution's package manager.

| Feature | Check in a terminal | Install on Kubuntu |
| --- | --- | --- |
| Extended USB readings | `python3 --version` | `sudo apt install python3` |
| Guided USB permission setup | `command -v konsole bash sudo udevadm` | `sudo apt install konsole bash sudo udev` |
| Terminal fallback for widget installation or removal | `command -v kpackagetool6` | `sudo apt install kpackagetool6` |

For the guided setup check, each of the four commands should print a path. You can proceed with basic monitoring if you skip optional USB setup.

## Install from the Plasma desktop

1. Right-click an empty area of the desktop and choose **Enter Edit Mode**.
2. Open **Add Widgets**, then choose **Get New Widgets** → **Install Widget From Local File…**.
3. Select `ups-buddies-v1.5.4.plasmoid` and complete the dialog.
4. Search for **UPS Buddies** in **Add Widgets** and drag it onto the desktop. Exit edit mode.

See the [KDE Plasma Handbook](https://docs.kde.org/stable_kf6/en/plasma-desktop/plasma-desktop/plasma-desktop.pdf#page=14) for the widget browser.

## Upgrade an existing copy

Open the same local-file installer and select the new `.plasmoid`. If Plasma offers to replace the existing package, accept the replacement. If the installer is unavailable or rejects the replacement, use the terminal fallback below. If an existing widget instance still shows the previous version, save your work and log out and back in.

### Terminal fallback

Use your normal desktop account. Adjust the file path if you saved the package elsewhere. For a first install:

```bash
kpackagetool6 --type Plasma/Applet --install "$HOME/Downloads/ups-buddies-v1.5.4.plasmoid"
```

For an upgrade:

```bash
kpackagetool6 --type Plasma/Applet --upgrade "$HOME/Downloads/ups-buddies-v1.5.4.plasmoid"
```

After a first install, add the widget through **Add Widgets**.

## Enable optional USB readings

1. Connect the UPS USB data cable and check that the widget shows basic battery status. This step requires no extra USB permissions.
2. If the widget shows **USB permission required**, use **Set up USB permissions**, or right-click the widget, open its settings, and go to **Hardware** → **Check USB permissions**.
3. If you want extended readings, choose **Install USB permissions** in **Hardware**. The setup opens Konsole and shows the proposed rule. Continue only if you recognise the rule and are happy to grant the active desktop user access to the matching USB interface. Administrator authentication may be required.
4. When prompted, reconnect only the UPS USB data cable, then press Enter. Use **Check USB permissions** again to verify access.

The v1.5.4 setup writes to `/etc/udev/rules.d/70-ups-buddies.rules`. If that file already exists and you cannot verify that it belongs to UPS Buddies, skip installation and removal of the rule. You can continue using basic monitoring. Leave the UPS mains and equipment power cables connected during this setup.

## Remove or roll back

1. If you installed the optional USB rule and no longer need it, open **Hardware** → **Remove USB permissions** while the widget is still available. Confirm only for a rule you know UPS Buddies created. Reconnect the USB data cable when prompted. Other rules can still grant access.
2. In desktop edit mode, remove the UPS Buddies instance. In **Add Widgets**, find UPS Buddies and use its uninstall control if available. If you only remove the desktop instance, the package remains installed.
3. To roll back, install a known working package from a local file after removing the current package, then add the widget again.

If the graphical uninstall control is unavailable, remove the package as your normal user:

```bash
kpackagetool6 --type Plasma/Applet --remove com.ktapps.upsbuddies
```

## Recover if Plasma crashes at login

Switch to a text console with **Ctrl+Alt+F3** and log in as your normal user. On a systemd-managed Plasma session, stop the shell and move the installed widget into a unique backup directory:

```bash
systemctl --user stop plasma-plasmashell.service
backup_dir=$(mktemp -d "$HOME/ups-buddies-recovery.XXXXXX") &&
  mv -- "$HOME/.local/share/plasma/plasmoids/com.ktapps.upsbuddies" "$backup_dir/"
```

After the move succeeds, try restarting the shell:

```bash
systemctl --user reset-failed plasma-plasmashell.service
systemctl --user start plasma-plasmashell.service
```

Return to your graphical session. If the shell does not recover, reboot through your usual system controls. If your distribution does not use this systemd user service, use its session controls to stop Plasma before moving the folder, then log back in or reboot. The moved package is kept in the backup directory.
