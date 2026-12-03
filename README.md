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

| ![UPS Buddies running on battery power](Screenshots/Screenshot_20261203_143429.png) | ![UPS Buddies running on AC mains](Screenshots/Screenshot_20261202_152811.png) |
| :---: | :---: |
| *Power Surge - Battery Mode* | *Online Mode* |
| ![UPS Buddies with no UPS connected](Screenshots/Screenshot_20261201_192411.png) | ![UPS Buddies showing the USB permission prompt](Screenshots/Screenshot_20261201_195349.png) |
| *UPS not connected* | *USB permissions missing for extended telemetry* |
| ![UPS Buddies General settings](Screenshots/Screenshot_20261203_144059.png) | ![UPS Buddies Hardware settings](Screenshots/Screenshot_20261203_144118.png) |
| *Widget Settings - General* | *Widget Settings - Hardware* |

## v1.5.4 pre-release hardware testing

Live testing has covered one APC Back-UPS BGM2200B-GR on Kubuntu 26.04 with Plasma 6.6.7 and Wayland. Feedback from other UPS models and Plasma 6 distributions is welcome. If you share your results, include your UPS model, distribution, Plasma version, which readings appeared, and any unexpected behaviour. Review screenshots for private information before posting.

[Quick install guide](UPS-Buddies-Quick-Install.md) · [v1.5.4 technical notes](UPS-Buddies-v1.5.4-README.md) · [kT Apps](https://ktapps.app/)
