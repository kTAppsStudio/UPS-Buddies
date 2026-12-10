# UPS Buddies development record

UPS Buddies (“Your desktop power companion.”) is a KDE Plasma widget by kT Apps. The stable development baseline is v1.5.4 and v1.6.0 was the first public release. See [AGENTS.md](AGENTS.md) for ongoing development instructions.

## Workspace baseline

The active source is packaged in `ups-buddies-v1.5.4.plasmoid`. Its metadata declares version `1.5.4`, plugin ID `com.ktapps.upsbuddies`, package structure `Plasma/Applet`, minimum Plasma API `6.0`, category `System Information`, theme icon `battery`, MIT licence, and author kT Apps. The archive has no standalone MIT licence file. The root `70-ups-buddies.rules` and the v1.5.0 instructions contain the historical APC-specific rule. The v1.5.4 archive excludes that rule and generates an interface-scoped one from the detected USB device. The historical tracked v1.5.4 test ZIP is a distribution wrapper containing the same-named plasmoid and two guides.

The root, versioned, and packaged v1.5.4 READMEs describe an experimental beta and say live v1.5.4 validation had not been performed. The owner’s handover records subsequent successful acceptance testing on one physical UPS. Preserve this distinction when updating documentation and assembling public claims.

## Release history

| Version | Development milestone |
| --- | --- |
| v1.0–v1.2 | Started as My UPS Monitor. v1.1 and v1.2 were associated with plasmashell crash loops after login. |
| v1.3 | Simplified the main QML representation by removing explicit Kirigami, Plasma Components and Canvas. Established stable UPower polling. |
| v1.4–v1.4.2 | Added APC-specific telemetry, USB permissions, estimated watts and battery colours. Compared readings with the physical UPS display. |
| v1.5.0 | Rebranded to UPS Buddies with plugin ID `com.ktapps.upsbuddies`, configurable thresholds and refresh interval, and visibility options. |
| v1.5.1 | Improved content sizing and automatic expansion. Desktop contraction remained manual. |
| v1.5.2 | Added guided USB permissions, Hardware settings, three telemetry visibility modes and improved generic UPower handling. HID telemetry still used model-specific matching. |
| v1.5.3 | Replaced model matching with descriptor parsing, USB interface association, capability discovery and generated permission rules. Live discovery found five fields and setup worked, but only runtime could be read successfully. |
| v1.5.4 | Accepted shorter feature responses, handled inherited voltage limits, and made `available` reflect the discovered capability set. The owner reports successful live acceptance on the APC test unit. |

## HID discoveries and regressions

- **Model strings can vary.** The APC Back-UPS BGM2200B-GR may report `BGM2200-MSX`. Earlier allowlists incorrectly excluded it. The native UPower sysfs path can end in `3-1:1.0/usbmisc/hiddev0`, while the corresponding HID path ends in `3-1:1.0/0003:051D:0002.0015`. The common USB interface ancestor provides the association independently of those names and assigned device numbers.
- **Capability discovery precedes permissions.** On the test system, the desktop user could read the sysfs HID descriptor while opening `/dev/hidraw0` was denied. This makes it possible to surface a setup prompt only after compatible fields have been discovered.
- **Report count can overstate the actual response.** The test descriptor declares a count of 23 for padding and carries it into subsequent feature declarations. Preserve the global state for valid multi-field reports and continue requesting the descriptor-sized buffer. Decode shorter replies when the target field is complete, using the returned byte count and report ID. v1.5.4 recovered the four fields lost in v1.5.3 this way, alongside the voltage bounds fix.
- **Voltage limits can be inherited.** A wider voltage field can inherit a logical maximum of 255. v1.5.4 tolerates that specific upper bound for input and battery voltage while preserving the logical minimum, other logical bounds, and physical plausibility checks.
- **Scaling is descriptor-derived.** On the test UPS, raw load, rated watts, input volts, and runtime seconds scale directly. Battery voltage scales by 0.01 to volts, then the helper encodes it in hundredths of a volt for QML. For example, JSON `battery: 2730.0` displays as 27.30 V. Collection ancestry distinguishes the shared Voltage usage for battery and input.
- **Permissions are optional.** The generated rule on the test hardware used vendor `051d`, product `0002`, and interface `00`, with `usb_id` and `uaccess`. These are test observations. The active local user gets device access and the widget limits its own usage to GET_FEATURE.

## Test evidence

The owner tested on Kubuntu 26.04 LTS, KDE Plasma 6.6.7 on Wayland, UPower 1.91.1, and an APC Back-UPS BGM2200B-GR using USB HID (2200 VA / 1320 W, USB `051d:0002`). The handover reports these v1.5.4 checks passed:

- Generic device association, dynamic descriptor parsing, and all five extended measurements.
- Estimated wattage, load comparison with the UPS display, and load changes while gaming.
- Automatic, Always show and Never show modes, warning colours, and settings persistence.
- Permission detection, guided installation, removal and recovery, and USB disconnection and reconnection.
- Mains-to-battery and battery-to-mains transitions, full reboot, and Plasma stability.

| Reading | AC mains | On battery |
| --- | --- | --- |
| Battery | 29%, charging | 31%, discharging |
| Load | 12% | 11% |
| Estimated power | 158 W | 145 W |
| Rated output | 1320 W | 1320 W |
| Input voltage | 229 V | 0 V |
| Battery voltage | 26.80 V | 24.80 V |
| Runtime | 11m 1s | 12m 19s |
| Warning | Unrecorded | Low |

The battery-mode 0 V input was a real reading. The owner separately verified KDE graceful shutdown on critical battery. Their KDE low and critical settings were 40% and 20%, with shutdown as the critical action. Their UPower percentage policy used 40/20/10 and `PowerOff`. The 10% UPower fallback action has yet to be verified independently. These settings are local observations.

On 3 December 2026, the six bundled `tests/test_generic.py` tests passed from a temporary extraction of the v1.5.4 package. They cover dynamic fields and report IDs, non-UPS descriptor rejection, voltage scaling, short replies and wrong IDs, offset/truncation/bounds behavior, and a mocked single-capability successful read. The Bash syntax check and ZIP integrity check also passed. The test run exercised neither live sysfs/udev behavior nor Plasma.

## Known limitations and release review findings

- Only one physical model has been tested. Extended telemetry supports selected standard HID Feature fields and unit encodings. Proprietary usages and some valid descriptor constructs, including long HID items, are unsupported. Review graceful fallback when candidate descriptors fail to parse.
- Scope is one UPS. The QML basic path selects the first UPower UPS entry, while the HID helper rejects multiple resolved UPS paths or multiple compatible interface matches. Review hotplug and ambiguous associations in the release candidate.
- Basic monitoring and discovery parse UPower CLI output. Test the output assumptions and runtime dependencies on intended Plasma 6 distributions. Review udev rule ordering and active-seat access on those targets.
- Guided permission setup depends on Konsole, sudo and udev. The current script confines operations to one fixed rule path, but it does not check ownership or contents before overwriting or deleting an existing file there. Resolve this before public distribution and test reinstall, removal, failure handling and the case where another rule retains access.
- Watts are estimated from load percentage and rated output. The outer desktop widget expands but may need manual shrinking after hiding sections. The last-read footer always says UPower, including when USB HID telemetry is displayed.
- The root legacy rule and old documentation can be mistaken for current setup instructions. Review their placement and release packaging while retaining the historical record.

## Manual Plasma crash-loop recovery

For a systemd-managed Plasma session, switch to a TTY with Ctrl+Alt+F3 and log in. As the affected desktop user, stop plasmashell and move the installed widget outside the plasmoid directory. Check for an existing backup at the destination before moving it.

```bash
systemctl --user stop plasma-plasmashell.service
mkdir -p "$HOME/plasma-widget-backup"
mv "$HOME/.local/share/plasma/plasmoids/com.ktapps.upsbuddies" \
   "$HOME/plasma-widget-backup/"
```

Reboot manually when ready, then reinstall a known working package if needed. These are emergency instructions for the owner. Automated development must leave the running desktop and installed widget alone unless the owner approves changes.

## KDE Store publication roadmap

1. **Review the baseline.** Keep v1.5.4 available for rollback. Review all source, fallback and error behavior, parser bounds, hardware independence, and the privilege boundary. Resolve permission-rule ownership and validate udev behavior. Verify current KDE Store and Get New Widgets requirements during release preparation.
2. **Prepare the product.** Create the logo and applet icon, apply targeted UI polish, and update the footer to show UPower or UPower + USB HID as appropriate. Finalise metadata, include the MIT licence file, and align all version references with 1.6.0.
3. **Prepare public material.** Finalise README, install/upgrade/removal and recovery instructions, required and optional dependencies, USB permission guidance, hardware compatibility, limitations, and release notes. Prepare screenshots and a store description with test claims limited to the hardware actually validated.
4. **Build and verify.** Produce `ups-buddies-v1.6.0.plasmoid` from the reviewed source. Inspect the archive and run the regression suite on its payload. With owner approval, exercise install, upgrade and rollback, test clean and permission-denied setups, and repeat hardware and Plasma startup/stability checks. Record any coverage gaps.
5. **Publish.** Obtain owner approval for the final package and listing. Publish the validated artifact and verify the resulting KDE Store listing and Get New Widgets installation path.

Proposed public compatibility statement

> UPS Buddies supports basic monitoring of USB-connected UPS devices recognised by Linux UPower. Extended electrical telemetry is automatically discovered when compatible standard USB HID measurements are available.


## Release preparation after v1.5.19

Version 1.5.20 is a local release candidate. Version 1.6.0 and publication require owner approval. Build with `scripts/build-release.sh`. The output directory is `dist/`. Use the same validated package and SHA-256 checksum for GitHub and KDE Store distribution. The build archive includes only the explicitly listed runtime files and the MIT licence.

- Metadata uses the project GitHub URL, the System Information category, and a conservative Plasma 6.6 minimum. Plasma 6.6.7 is the owner-tested environment for earlier builds. The minimum does not imply tests on every Plasma 6.6 installation.
- The supplied PNG is bundled byte-for-byte, including its transparency. The footer and runtime applet icon use package-relative paths. KDE's metadata icon is an icon-theme name and the About view reads that metadata directly. The standard battery icon provides a portable fallback for About and the widget browser. Store artwork uses the supplied logo without changing the icon theme.
- v1.5.19 could pass unprivileged script output to an elevated write and overwrite or remove any existing file at its fixed rule path. The candidate runs discovery and rule preview unprivileged and gives the administrator separate, deliberate control of rule changes. The legacy root rule is retained for historical reference and excluded by the package allowlist.
- The UI invalidates pending HID results when monitoring is disabled or the UPower identity changes. Dependency and basic read errors are surfaced separately from a normal disconnect. Hardware setup keeps a single check in flight and reports time-outs. No design or power-policy behavior was added.

See [the manual acceptance checklist](marketplace/ACCEPTANCE.md) and [the marketplace assets](marketplace/README.md).


### Guided USB permissions in v1.5.22

The owner restored Add and Remove in Konsole without a separately installed helper. The widget invokes these actions only on explicit request. The script shows the scoped rule and requests confirmation before sudo. It validates the rule format, stages it in the root-controlled udev directory and uses a hard link to publish it without replacing an existing rule. Removal requires the UPS Buddies marker and exact rule syntax on a regular root-controlled file, then rechecks the reviewed contents after authentication. Unmarked rules from older builds require manual review. Manual alternatives remain in the Hardware tab and Quick Install guide.

### v1.6.0 release preparation

Built `dist/ups-buddies-v1.6.0.plasmoid` after the owner approved the version. The package uses the validated v1.5.24 runtime payload. See the [acceptance record](marketplace/ACCEPTANCE.md) for completed validation and remaining checks. Store listing artwork and publication are managed separately from the package.

### v1.6.1 release notes

The owner confirmed that v1.6.1 was published on the [KDE Store](https://store.kde.org/p/2383824/).

- Added optional read-only local and remote NUT monitoring, using the installed `upsc` client. Each widget selects one UPS. UPower with optional USB HID remains the default.
- Added server settings, UPS discovery, a connection test, and guided client installation in Hardware. The installer hands off the fixed command to Konsole on supported APT systems. Connection security remains with the installed NUT client.
- NUT telemetry expires with its basic status. The widget discards pending poll results from a previous connection and hides the local UPower policy and USB permission controls in NUT mode.
- Validated the default USB path, NUT target selection, zero and missing readings, combined battery and low-battery flags, failed polls, recovery, and switching back to USB in an isolated offscreen Plasma viewer with simulated `upsc` and UPower output. The Hardware tab detected the simulated client, discovered two UPS names, and completed a connection test. Live NUT servers and package installation through the Hardware button were outside this fixture. The 15 package regression tests passed on source and extracted payload. The archive and SHA-256 checksum passed verification. The local Plasma package upgraded from v1.6.0 to v1.6.1 and the Plasma shell service was active after restart.
- Added a Hardware warning for UPower / USB when UPower lists no UPS and the standard local NUT endpoint responds. An isolated Plasma fixture verified the warning with local NUT present, its removal when UPower detects a UPS, and its absence if the local NUT connection is refused.
- The owner confirmed live local NUT readings, the local NUT warning, recovery of UPower detection after stopping NUT and reconnecting the USB data cable, and successful widget operation after logout and login. The [NUT user guide](UPS-Buddies-NUT-Guide.md) documents setup and switching. Live remote NUT and KDE Store delivery remain to be verified.
