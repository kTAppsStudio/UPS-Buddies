# UPS Buddies v1.5.4 --- Quick Install Guide

**kT Apps \| Pre-release hardware testing \| https://ktapps.app/**

Thank you for helping test UPS Buddies, a KDE Plasma widget for USB-connected UPS devices.

## 1. Requirements

-   Linux with KDE Plasma 6 (developed on Kubuntu 26.04, Plasma 6.6.7).
-   One UPS connected via a USB data cable.
-   UPower, Python 3 and `kpackagetool6`.
-   Konsole and administrator access for optional extended USB telemetry setup.

On Kubuntu, install any missing dependencies:

``` bash
sudo apt install upower python3 konsole kpackagetool6
```

Other distributions may use different package names. No NUT or extra Python packages are required by the widget.

## 2. Install the widget

Save `ups-buddies-v1.5.4.plasmoid` in Downloads. Open Konsole and run as your normal user:

``` bash
kpackagetool6 --type Plasma/Applet --install "$HOME/Downloads/ups-buddies-v1.5.4.plasmoid"
```

If already installed, use `--upgrade` instead of `--install`. Adjust the path if you saved the file elsewhere.

Alternatively, in Plasma's Add Widgets interface, use Install Widget From Local File if available and select the `.plasmoid` file.

Enter desktop/panel edit mode, choose Add Widgets, search for **UPS Buddies**, and add it. If necessary, log out and back in, or restart Plasma on systems using its systemd user service:

``` bash
systemctl --user restart plasma-plasmashell.service
```

## 3. Connect and configure the UPS

Connect the USB data cable. Basic monitoring uses UPower and should not require special USB permissions. To check detection:

``` bash
upower -e
upower -d
```

Right-click UPS Buddies and open its configuration, then open **Hardware**. Follow the guided USB permission setup if extended telemetry requires access. Review the generated device-specific udev rule before authorizing it; administrator authentication may be required. Reconnect the USB data cable if instructed, then refresh the widget.

Do not copy another user's udev rules or run the widget as root. The optional rule grants device access to the active local user, not enforced read-only access.

Configure the refresh interval and display preferences as desired. Keep your existing KDE/UPower power-management settings; widget warning thresholds are not a substitute for the system's shutdown policy.

## 4. Quick testing checklist

-   [ ] UPS is detected and manufacturer/model information is correct where available.
-   [ ] Battery percentage and AC/battery status match the UPS display.
-   [ ] Extended readings (load, estimated watts, rated power, voltages and runtime) are accurate where supported.
-   [ ] Readings refresh automatically and manually.
-   [ ] Disconnecting/reconnecting only the USB data cable is handled correctly.
-   [ ] Widget survives logout/login or reboot without Plasma instability.

Optional: after saving all work, with sufficient battery charge and no critical equipment at risk, briefly interrupt the UPS mains input using a safe method permitted by its manufacturer. Verify battery mode and restore mains promptly. Do not deliberately drain the battery for this test.

Not all UPS models expose every measurement. Missing extended telemetry does not necessarily mean installation failed. Estimated watts are not a direct power measurement.

## 5. Feedback

Please send the UPS brand/model, Linux distribution, Plasma version, a screenshot of the widget and Hardware settings, and any missing/incorrect readings or stability issues. Useful commands:

``` bash
plasmashell --version
lsusb
upower -d
```

Review output and screenshots for serial numbers, usernames and other private information before sharing.

## 6. Uninstall / recovery

Remove the widget from the desktop or panel, then run:

``` bash
kpackagetool6 --type Plasma/Applet --remove com.ktapps.upsbuddies
```

If Plasma becomes unusable, switch to a text console with Ctrl+Alt+F3, log in as your normal user, and move the widget out of Plasma's search path:

``` bash
systemctl --user stop plasma-plasmashell.service
mkdir -p "$HOME/plasma-widget-backup"
mv "$HOME/.local/share/plasma/plasmoids/com.ktapps.upsbuddies" \
   "$HOME/plasma-widget-backup/com.ktapps.upsbuddies-$(date +%s)"
systemctl --user reset-failed plasma-plasmashell.service
systemctl --user start plasma-plasmashell.service
```

These service commands assume a systemd-managed Plasma session. Return to your graphical session or log out and back in if necessary. If you installed an optional udev rule, uninstalling the widget may leave it behind; remove only the rule created for UPS Buddies if no longer needed, reload udev rules and reconnect the USB cable.

This is a pre-release test build. Hardware compatibility is not yet established across all UPS models.
