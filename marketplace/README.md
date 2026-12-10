# KDE Store listing assets

[Published KDE Store listing](https://store.kde.org/p/2383824/)

**Name** UPS Buddies  
**Publisher** kT Apps  
**Category** Plasma 6 Monitoring  
**Licence** MIT  
**Website** https://github.com/kTAppsStudio/UPS-Buddies

## Short description

Monitor one UPS from your KDE Plasma desktop through UPower/USB or a local or remote NUT server.

## Detailed description

UPS Buddies shows charge, power source, battery state, communication status, and warnings for one UPS per widget. UPower / USB is the default provider. Optional USB HID telemetry adds load percentage, rated output, input and battery voltages, and estimated runtime when the connected hardware exposes compatible standard measurements. The optional NUT provider reads an existing local or remote server through `upsc` and displays reported real power when available. It can estimate wattage from load and rated output when both are available.

Use Appearance settings to choose which details are shown. In USB mode, the widget can show UPower policy information. The widget monitors UPS status and leaves shutdown management to the system. Basic monitoring uses your normal desktop account. An administrator can enable optional access to compatible USB interfaces after reviewing a device-specific rule.

## Installation requirements and limitations

- KDE Plasma 6.6 or newer, Plasma5Support, and GNU coreutils.
- **UPower / USB** requires UPower. Optional USB HID readings require Python 3. Guided USB permission setup uses Bash, Konsole, sudo, and udev.
- **NUT** requires the optional `upsc` client and an existing NUT server. Use a trusted LAN or VPN for remote monitoring. The Hardware tab offers guided client installation on supported APT systems.
- A local NUT driver can claim the USB interface from UPower when both use the same UPS. Readings vary by model and provider. See the [NUT user guide](https://github.com/kTAppsStudio/UPS-Buddies/blob/HEAD/UPS-Buddies-NUT-Guide.md).
- The desktop widget may require manual height reduction after hiding rows.

## v1.6.1 release notes

Added optional read-only monitoring through local and remote NUT servers, with UPS discovery and connection testing in Hardware. UPower / USB remains the default. Hardware also warns when UPower detects no UPS and the local NUT server responds. The footer now labels the active monitoring source.

## v1.6.0 release notes

First KDE Store release. Includes basic UPower monitoring, generic HID telemetry, configurable display and polling, a bundled logo, unprivileged USB access checks, and optional administrator-confirmed rule setup and removal.

## Artwork

The [approved product logo](ups-buddies-logo.png) is available for the listing. The screenshot references below are real captures from older builds and serve as a shot list for future updates.

| Recommended capture | Existing reference | Retake reason |
| --- | --- | --- |
| Mains operation with telemetry | [Online mode](screenshots/online.png) | Current footer, logo and layout |
| Battery operation | [Battery mode](screenshots/battery.png) | Current footer and power-policy layout |
| Appearance controls | [General settings](screenshots/general.png) | New Appearance tab and visibility controls |
| Hardware settings | [Hardware settings](screenshots/hardware.png) | Provider selection, NUT setup, and USB permission controls |

Capture actual hardware output and remove personal information before uploading.

## Simulated screenshots

For review without a UPS, run `/usr/bin/python3 scripts/capture-simulated.py` from the repository root. The preview needs Python with PyQt6/Qt Quick (on Kubuntu, `python3-pyqt6.qtquick`) and the widget's Qt Quick controls. All images are saved under `dist/screenshots-simulated/` and marked **SIMULATED**. Pass a scene name such as `on-battery` or `settings-hardware` to capture only that view.

The script feeds mock UPower text and HID JSON into a temporary copy of the widget. It also renders the widget's General, Appearance and Hardware settings pages. Plasma supplies the About and Keyboard Shortcuts tabs, so the offscreen preview excludes those two. The on-battery scene represents the widget state after an AC interruption. UPS Buddies has no separate surge event indicator. These images show illustrative figures and are separate from the real-hardware listing captures.
