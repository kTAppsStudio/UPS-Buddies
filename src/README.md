# UPS Buddies v1.5.19 development build

UPS Buddies monitors one USB UPS on KDE Plasma 6. Basic monitoring uses UPower. Optional electrical telemetry uses standard USB HID Feature reports.

## Changes in v1.5.19

- The logo appears beside the UPS Buddies footer text and shares its visibility toggle.

## Changes in v1.5.18

- The About tab and Add Widgets browser use the `upsbuddies` theme icon. Register the bundled PNG as `upsbuddies.png` under `icons/hicolor/512x512/apps/` in the user's data directory for those views.

## Changes in v1.5.17

- The About tab and Add Widgets browser use the `battery-ups-buddies` theme icon when the logo is registered in the user's icon theme. Breeze falls back to its UPS icon when the custom icon is absent.

## Changes in v1.5.16

- The running applet uses the bundled UPS Buddies logo.

## Changes in v1.5.15

- The About description now reads “UPS monitoring for KDE Plasma”.

## Changes in v1.5.14

- The About tab links to the UPS Buddies GitHub repository.

## Changes in v1.5.13

- Hiding the Rated output detail row keeps the rated wattage label on the load bar.

## Changes in v1.5.12

- Appearance can independently hide the footer title, last-read timestamp and monitoring source.

## Changes in v1.5.11

- Appearance has an optional UPS brand label. Enter a short label such as APC or leave the field blank to use the detected brand.

## Changes in v1.5.10

- The desktop widget uses a compact preferred width so changes to visible rows no longer request a wider widget. Content still sets the height.

## Changes in v1.5.9

- The monitoring source appears on a separate line below Last read.

## Changes in v1.5.8

- Power policy details have their own section below Extended telemetry and are still controlled from Appearance.
- The footer starts with the widget name on the Last read line.

## Changes in v1.5.7

- Appearance uses alternating row backgrounds and a single eye icon button for each element. The button icon reflects whether the element is visible.

## Changes in v1.5.6

- Appearance lists one widget element per row, with its description on the left and a visibility switch on the right. Existing visibility settings carry forward.

## Changes in v1.5.5

- The footer has a separator and displays the widget name in the same style as the last-read line. The source changes to **UPower + USB HID** while extended readings are current, including when only some supported readings are available.
- Appearance settings now control power policy details and extended telemetry mode. Individual checkboxes control the UPS brand and model, power source, battery status, communication, warning, rated output, input voltage, battery voltage and estimated runtime. All nine are visible by default. Existing policy and telemetry preferences carry forward.
- Hiding rated output leaves the estimated wattage calculation available. Never show still stops extended polling.

This is a development build. Keep the v1.5.4 package available for rollback.
