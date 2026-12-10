# Release acceptance

The owner reported that v1.6.0 was published on 9 December 2026. Clean-account installation through Get New Widgets remains to be verified in this checklist. [KDE Store listing](https://store.kde.org/p/2383824/)

- On a clean Plasma 6.6 user account, install the candidate through **Install Widget From Local File**. Check the package version, licence, standard battery icon in About and Add Widgets, bundled footer logo, and upgrade from the previous package.
- With the KDE Store listing available for testing, verify its approved product artwork and **Get New Widgets** delivery with the same archive. A local-file installation only exercises the installed widget views.
- Exercise desktop and panel placement, narrow layouts, many hidden rows, light and dark themes, two widget instances monitoring one device, configuration persistence, rapid setting changes, removal while polling, restart, and logout/login. Watch for QML errors and check that Plasma remains responsive.
- Start without a UPS and connect one. Check basic battery, mains, warning, and communication readings. Disconnect and reconnect USB, switch supplies only where safe, and ensure the old HID readings clear. Keep shutdown policy under KDE and UPower.
- Try a compatible UPS without hidraw access and verify that the preview is scoped to the right interface. With explicit administrator approval in the test environment, apply the rule, reconnect, check access, then verify removal and repeated use. Check existing foreign and legacy rules using a disposable test system. Never test by modifying an unrelated live rule.
- Test a UPower-supported UPS without compatible HID measurements, a partial capability set, and unavailable and zero-valued readings. Compare data against the actual unit. Test missing Python, missing or stopped UPower, command time-outs, and malformed or stale responses in a disposable environment. Verify basic monitoring stays usable whenever UPower works.
- Recheck package SHA-256, final screenshots, documentation links and listing metadata. Record exact package, platform, hardware, evidence and any gaps. Obtain approval before publishing.

## v1.5.20 local-file test

The owner installed the candidate through Plasma's local-file installer on a separate Kubuntu account. Screenshots confirm version 1.5.20, MIT in About, the standard battery icon in About and the installed widget browser, and the bundled UPS Buddies logo in the widget footer. The widget showed basic and extended telemetry on the APC Back-UPS BGM2200B-GR. KDE Store delivery and listing artwork remain to be verified separately.

## v1.6.0 release package

The owner reported successful guided USB permission testing in the tester account and approved moving to v1.6.0 after the v1.5.24 workflow change. The release package contains byte-for-byte identical runtime files to v1.5.24. All 15 automated tests passed. The package checksum, offscreen QML loading, clean install, upgrade from v1.5.24, and removal through KPackage passed in an isolated data directory. Final desktop and Store delivery checks remain to be performed on the release artifact.

The tester account showed v1.6.0 in About and the older permission-button label in the widget. The release archive and the copy supplied to the tester both contain the updated **Set up USB permissions** button and its Konsole action. Recheck the button after restarting the tester account's Plasma shell. The installed QML in that account has not been inspected.

## v1.6.1 release package

- The owner confirmed publication of v1.6.1 on the [KDE Store](https://store.kde.org/p/2383824/).
- Verified clean installation, upgrade from v1.6.0, removal, and reinstallation of v1.6.0 using KPackage in an isolated data directory. The v1.6.1 archive and checksum passed verification.
- On the owner's Kubuntu 26.04 system with an APC Back-UPS BGM2200B-GR and NUT 2.8.4, the owner confirmed live readings through localhost, the Hardware warning, a successful return to UPower / USB after stopping NUT and reconnecting the USB data cable, and normal widget operation after logout and login.
- Remote targeting and poll recovery were exercised with simulated responses. Live remote NUT and v1.6.1 delivery through **Get New Widgets** remain open.
