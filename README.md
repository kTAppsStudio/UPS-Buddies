# UPS Buddies

*Your desktop power companion.*

UPS Buddies is a KDE Plasma 6 widget by kT Apps that shows the status of one USB-connected uninterruptible power supply (UPS). It uses Linux UPower for basic monitoring and discovers optional electrical readings through standard USB HID measurements.

## What it shows

- **Battery and power status** including charge percentage, charging or discharging state, AC mains or battery power, communication status, and UPower warnings.
- **Optional electrical telemetry** including output load, rated output power, input voltage, battery voltage, and estimated runtime, depending on what the UPS exposes.
- **Estimated power use** calculated from output load and rated output power when both are available.
- **Configurable display** with visual battery thresholds, a refresh interval, and controls for showing telemetry and UPower policy details.

Basic monitoring requires a USB UPS recognised by UPower and needs no additional USB permissions. Compatible HID readings may require optional device access. KDE and UPower continue to manage system power policy and shutdown.

## Screenshots

These v1.6.0 previews use simulated UPower and USB HID readings.

| ![UPS Buddies running on battery power](Screenshots/Simulated/on-battery.png) | ![UPS Buddies showing extended telemetry on AC mains](Screenshots/Simulated/extended-telemetry.png) |
| :---: | :---: |
| *Running on battery* | *Online with extended telemetry* |
| ![UPS Buddies with no UPS connected](Screenshots/Simulated/ups-disconnected.png) | ![UPS Buddies showing the USB permission prompt](Screenshots/Simulated/usb-permission-required.png) |
| *UPS not connected* | *USB permission required* |

| ![UPS Buddies General settings](Screenshots/Simulated/settings-general.png) | ![UPS Buddies Appearance settings](Screenshots/Simulated/settings-appearance.png) | ![UPS Buddies Hardware settings](Screenshots/Simulated/settings-hardware.png) |
| :---: | :---: | :---: |
| *General* | *Appearance* | *Hardware* |

## Supported platforms and hardware

Version 1.6.0 targets Linux with KDE Plasma 6.6 or newer. The owner tested earlier builds with an APC Back-UPS BGM2200B-GR on Kubuntu 26.04, Plasma 6.6.7 on Wayland, and UPower 1.91.1. Support for other models depends on UPower detection and the standard HID measurements the UPS exposes.

Basic monitoring requires UPower, Plasma5Support, and GNU `timeout`. Python 3 is needed for extended readings. Bash is required to preview an optional USB rule. No separate UPS monitoring daemon or administrator access is needed for basic monitoring.

## Install and troubleshoot

Install **UPS Buddies** through **Get New Widgets** in Plasma, or install the `.plasmoid` package through **Install Widget From Local File**. [UPS Buddies on the KDE Store](https://store.kde.org/p/2383824/)

The [Quick Install guide](UPS-Buddies-Quick-Install.md) covers installation and upgrades, dependency checks, optional USB permission setup and removal, troubleshooting, uninstallation, and recovery if Plasma fails to start.

## Known limitations

- Supports one local USB UPS. Optional readings vary with hardware, and wattage is estimated from load and rated output.
- The desktop widget expands for additional rows. Use desktop edit mode to shrink the outer widget after hiding rows.
- The bundled logo appears on the running applet and in its footer. Plasma's metadata-driven About tab and Add Widgets list use the standard battery icon.

[Report an issue](https://github.com/kTAppsStudio/UPS-Buddies/issues) · [MIT licence](LICENSE) · [Development and release notes](DEVELOPMENT.md)
