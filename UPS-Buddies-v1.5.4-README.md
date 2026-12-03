# UPS Buddies v1.5.4 technical notes

UPS Buddies is a Plasma 6 applet by kT Apps. Version 1.5.4 is a pre-release build for testing on additional USB UPS models and Plasma 6 distributions. Its package ID is `com.ktapps.upsbuddies` and its metadata declares a minimum Plasma API of 6.0. See the [quick install guide](UPS-Buddies-Quick-Install.md) for setup, upgrading, removal and recovery.

## Monitoring paths

The QML widget uses separate Plasma5Support executable data sources for basic and extended monitoring.

- **UPower** supplies the UPS identity, charge percentage, battery state, AC or battery status, and warnings. The applet reads UPower's command-line output in the C locale. Optional policy rows use the UPower daemon's critical action and values read from the local UPower configuration file. This path remains available without hidraw permissions or compatible electrical telemetry.
- **USB HID** discovery starts with the UPower UPS device's native sysfs path. A Python helper resolves the USB interface ancestor and looks for a matching hidraw interface on that branch. It reads the report descriptor from sysfs before opening the device, so it can discover compatible fields even when device access is denied. Discovery uses interface ancestry and descriptor capabilities without a manufacturer or model allowlist. Ambiguous USB HID associations leave basic monitoring available.

Plasma 6, its Qt Quick and Plasma5Support runtime, UPower and the system time-out utility support monitoring. Extended reads use Python 3 and Linux sysfs/hidraw. Guided optional permission setup uses Bash, Konsole, sudo and udev. No additional UPS daemon or third-party Python packages are required.

## Electrical readings and decoding

| Reading | Helper JSON key | Unit |
| --- | --- | --- |
| Output load | `load` | Percent |
| Rated output power | `rated` | Watts |
| Input voltage | `input` | Volts |
| Battery voltage | `battery` | Hundredths of a volt |
| Estimated remaining runtime | `runtime` | Seconds |

The parser uses selected standard HID Power Device and Battery System Feature usages. It derives report IDs, bit offsets, sizes, signedness and scaling from the descriptor. Collection context distinguishes input voltage from battery voltage. QML estimates power as rated watts × load percentage ÷ 100 and marks the result with a tilde. Missing or invalid measurements are omitted by the helper. A genuine zero, such as 0 V input while on battery, is displayed as a reading.

The helper distinguishes `available`, `partial`, `unsupported`, `permission_denied`, `read_failed`, and `disconnected`. A UPS can be fully available with fewer than five capabilities. Partial status means some of its discovered readings succeeded and others did not. The widget tracks freshness independently for basic and HID data. Polling defaults to five seconds, is adjustable from 1 to 60 seconds, and uses a stale timeout of 15 seconds or three refresh intervals, whichever is greater.

## Display and policy

**Automatic** shows known-compatible telemetry and relevant setup messages. **Always show** also exposes unavailable readings and status messages. **Never show** hides the section and stops its polling. Visual battery thresholds default to 40% low, 20% critical, and 10% action reference. Those values affect presentation only. The warning row follows UPower's actual warning level, and the widget leaves KDE and UPower shutdown policy in charge.

## USB access

The helper opens hidraw in read-only mode and uses HID GET_FEATURE requests. Guided setup can create a udev rule scoped to the discovered vendor ID, product ID, and interface number after user confirmation and administrator authentication. The rule grants the active local desktop user access to the matching device interface. The helper's read-only operation and the operating system's device access grant are separate.

## What changed in v1.5.4

- Feature responses may be shorter than the full descriptor-derived report size. The helper accepts them when the report ID matches and all bytes for the requested field are present. It preserves inherited report counts and descriptor-derived offsets.
- A wider voltage field can inherit a logical maximum of 255. This version permits that specific exception while retaining independent measurement bounds.
- Availability is based on the capabilities discovered for the connected device.

## Validation and limitations

The developer tested v1.5.4 on an APC Back-UPS BGM2200B-GR with Kubuntu 26.04, Plasma 6.6.7 on Wayland, and UPower 1.91.1. All five HID readings were observed, along with USB reconnect, mains and battery transitions, permission setup and removal, settings persistence, and Plasma stability after reboot. Six bundled synthetic tests cover descriptor discovery, scaling, response length and field validation, and status on a smaller capability set.

The applet supports a single locally connected UPS. Extended coverage depends on the fields and encodings the unit exposes. Proprietary usages and some descriptor formats are outside the current parser's coverage. The desktop widget can expand for additional rows and may need manual resizing when rows disappear. The last-read footer currently identifies UPower even while the HID section is active.
