# KDE Store listing assets

[Published KDE Store listing](https://store.kde.org/p/2383824/)

**Name** UPS Buddies  
**Publisher** kT Apps  
**Category** Plasma 6 Monitoring  
**Licence** MIT  
**Website** https://github.com/kTAppsStudio/UPS-Buddies

## Short description

Monitor a USB UPS from your KDE Plasma desktop, with battery status, power source, and optional electrical readings.

## Detailed description

UPS Buddies shows charge, power source, battery state, communication status, and warnings for a USB UPS recognised by Linux UPower. Optional USB HID telemetry adds load percentage, rated output, input and battery voltages, and estimated runtime when the connected hardware exposes compatible standard measurements. When load and rated power are both available, the widget estimates power use.

Use Appearance settings to choose which details are shown. The widget reports UPower policy information and leaves system power management and shutdown to KDE and UPower. Basic monitoring uses your normal desktop account. An administrator can enable optional access to compatible USB interfaces after reviewing a device-specific rule.

## Installation requirements and limitations

- KDE Plasma 6.6 or newer, UPower, Plasma5Support, and GNU coreutils.
- Python 3 for electrical readings. Bash for permission checks and rule preview. Konsole, sudo and udev for guided changes to optional USB permissions.
- One local USB-connected UPS. Additional electrical readings vary by model and firmware. Earlier versions were tested on the APC Back-UPS BGM2200B-GR under Kubuntu 26.04 and Plasma 6.6.7 on Wayland.
- The desktop widget may require manual height reduction after hiding rows. Estimated watts are calculated from load and rated output.

## v1.6.0 release notes

First KDE Store release. Includes basic UPower monitoring, generic HID telemetry, configurable display and polling, a bundled logo, unprivileged USB access checks, and optional administrator-confirmed rule setup and removal.

## Artwork

The [approved product logo](ups-buddies-logo.png) is available for the listing. The screenshot references below are real captures from older builds and serve as a shot list for future updates.

| Recommended capture | Existing reference | Retake reason |
| --- | --- | --- |
| Mains operation with telemetry | [Online mode](screenshots/online.png) | Current footer, logo and layout |
| Battery operation | [Battery mode](screenshots/battery.png) | Current footer and power-policy layout |
| Appearance controls | [General settings](screenshots/general.png) | New Appearance tab and visibility controls |
| Hardware settings | [Hardware settings](screenshots/hardware.png) | Permission check and preview workflow has changed |

Capture actual hardware output and remove personal information before uploading.

## Simulated screenshots

For review without a UPS, run `/usr/bin/python3 scripts/capture-simulated.py` from the repository root. The preview needs Python with PyQt6/Qt Quick (on Kubuntu, `python3-pyqt6.qtquick`) and the widget's Qt Quick controls. All images are saved under `dist/screenshots-simulated/` and marked **SIMULATED**. Pass a scene name such as `on-battery` or `settings-hardware` to capture only that view.

The script feeds mock UPower text and HID JSON into a temporary copy of the widget. It also renders the widget's General, Appearance and Hardware settings pages. Plasma supplies the About and Keyboard Shortcuts tabs, so the offscreen preview excludes those two. The on-battery scene represents the widget state after an AC interruption. UPS Buddies has no separate surge event indicator. These images show illustrative figures and are separate from the real-hardware listing captures.
