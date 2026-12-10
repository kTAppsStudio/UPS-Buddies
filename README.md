# UPS Buddies

*Your desktop power companion.*

UPS Buddies is a KDE Plasma 6 widget by kT Apps that shows the status of one uninterruptible power supply (UPS) per widget. It defaults to Linux UPower and optional USB HID telemetry, and can also read a local or remote Network UPS Tools (NUT) server.

## What it shows

- **Battery and power status** including charge percentage, charging or discharging state, AC mains or battery power, communication status, and warnings from the selected provider.
- **Optional electrical telemetry** including output load, rated output power, input voltage, battery voltage, and estimated runtime, depending on what the UPS exposes.
- **Estimated power use** calculated from output load and rated output power when both are available.
- **Configurable display** with visual battery thresholds, a refresh interval, and controls for showing telemetry and UPower policy details.

Basic monitoring requires a USB UPS recognised by UPower and needs no additional USB permissions. Compatible HID readings may require optional device access. KDE and UPower continue to manage system power policy and shutdown.

## Screenshots

These previews use simulated data. The Hardware settings preview shows NUT setup in v1.6.1.

| ![UPS Buddies running on battery power](Screenshots/Simulated/on-battery.png) | ![UPS Buddies showing extended telemetry on AC mains](Screenshots/Simulated/extended-telemetry.png) |
| :---: | :---: |
| *Running on battery* | *Online with extended telemetry* |
| ![UPS Buddies showing telemetry from NUT](Screenshots/Simulated/nut-telemetry.png) | ![UPS Buddies with no UPS connected](Screenshots/Simulated/ups-disconnected.png) |
| *Online with NUT telemetry* | *UPS not connected* |
| ![UPS Buddies showing the USB permission prompt](Screenshots/Simulated/usb-permission-required.png) | |
| *USB permission required* | |

| ![UPS Buddies General settings](Screenshots/Simulated/settings-general.png) | ![UPS Buddies Appearance settings](Screenshots/Simulated/settings-appearance.png) | ![UPS Buddies Hardware settings](Screenshots/Simulated/settings-hardware.png) |
| :---: | :---: | :---: |
| *General* | *Appearance* | *Hardware* |

## Supported platforms and hardware

Version 1.6.1 targets Linux with KDE Plasma 6.6 or newer. USB compatibility depends on UPower detection and the standard HID measurements the UPS exposes. In NUT mode, compatibility and available readings depend on the NUT server and its UPS driver.

Basic USB monitoring requires UPower, Plasma5Support, and GNU `timeout`. Python 3 is needed for extended readings. Bash is required to preview an optional USB rule. Basic USB monitoring needs no separate UPS daemon or administrator access.

For NUT monitoring, select **Network UPS Tools (NUT)** under **Settings → Hardware**. This mode requires the optional `upsc` client and an existing NUT server. Use a trusted LAN or VPN for remote monitoring. See the [NUT user guide](UPS-Buddies-NUT-Guide.md) for installing NUT and switching providers.

## Install and troubleshoot

Install **UPS Buddies** through **Get New Widgets** in Plasma, or install the `.plasmoid` package through **Install Widget From Local File**. [UPS Buddies on the KDE Store](https://store.kde.org/p/2383824/)

A local NUT driver can claim the USB interface from UPower when both use the same UPS. Switching providers in the widget does not stop NUT services. Verify which service sees the UPS if you rely on it for automatic shutdown.

The [Quick Install guide](UPS-Buddies-Quick-Install.md) covers installation and upgrades, dependency checks, optional USB permission setup and removal, troubleshooting, uninstallation, and recovery if Plasma fails to start.

## Known limitations

- NUT mode uses the connection security settings supported by your installed `upsc` version. Configure any credentials, TLS certificates, and certificate verification in the NUT client. Use a trusted LAN or VPN for remote monitoring. [NUT client configuration](https://networkupstools.org/docs/man/nutauth.conf.html)
- Optional readings vary with hardware. NUT displays reported real power when available. Otherwise, wattage is estimated from load and rated output.
- The desktop widget expands for additional rows. Use desktop edit mode to shrink the outer widget after hiding rows.
- The bundled logo appears on the running applet and in its footer. Plasma's metadata-driven About tab and Add Widgets list use the standard battery icon.

[Report an issue](https://github.com/kTAppsStudio/UPS-Buddies/issues) · [MIT licence](LICENSE) · [Development and release notes](DEVELOPMENT.md)
