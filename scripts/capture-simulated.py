#!/usr/bin/env python3
"""Render labelled, simulated screenshots of the widget and its settings pages."""

import argparse
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Fusion")

from PyQt6.QtCore import QEventLoop, QTimer, QUrl, Qt
from PyQt6.QtGui import QColor, QFont, QGuiApplication, QImage, QPainter
from PyQt6.QtQuick import QQuickView

ROOT = Path(__file__).resolve().parents[1]
DEMO = {"load": 14, "rated": 1320, "input": 232, "battery": 2780, "runtime": 1820}
SCENARIOS = {
    # Label, battery %, UPower state, warning, HID status, telemetry mode, HID readings.
    "ups-disconnected": ("UPS not connected", None, "", "", "disconnected", 1, {}),
    "ups-connected": ("UPS connected · basic monitoring", 100, "fully-charged", "none", "unsupported", 2, {}),
    "usb-permission-required": ("USB permission required", 100, "fully-charged", "none", "permission_denied", 0, {}),
    "extended-telemetry": ("Extended telemetry", 100, "fully-charged", "none", "available", 0, DEMO),
    "nut-telemetry": ("NUT telemetry", 100, "charging", "none", "available", 0, DEMO),
    "on-battery": ("Mains interruption · running on battery", 78, "discharging", "discharging", "available", 0,
                   dict(DEMO, input=0, battery=2510, runtime=1460)),
    "battery-charging": ("Battery charging", 62, "charging", "none", "available", 0,
                         dict(DEMO, battery=2590, runtime=950)),
    "battery-empty": ("Battery empty", 0, "empty", "action", "unsupported", 2, {}),
    "battery-full": ("Battery full", 100, "fully-charged", "none", "available", 0, dict(DEMO, load=8)),
    "telemetry-partial": ("Some readings unavailable", 73, "charging", "none", "partial", 0,
                          {"input": 230, "runtime": 1210}),
    "telemetry-unsupported": ("Extended telemetry unsupported", 100, "fully-charged", "none", "unsupported", 1, {}),
}
SETTINGS = {
    "settings-general": "General",
    "settings-appearance": "Appearance",
    "settings-hardware": "Hardware",
}
DATA_SOURCE = '''import QtQuick
QtObject {
    property string engine
    property var connectedSources: []
    signal newData(string sourceName, var data)
    function connectSource(source) {
        const output = source.includes("upower -d") ? previewFixture.upower
                     : source.includes("upower -e") ? previewFixture.upowerDevices
                     : source.includes("upsc ") && !source.startsWith("bash -c ") ? previewFixture.nut
                     : source.startsWith("bash -c ") && source.includes("type -P upsc") ? ""
                     : source.endsWith(" check") ? previewFixture.check : previewFixture.hid
        Qt.callLater(() => newData(source, {"exit code": 0, stdout: output, stderr: ""}))
    }
    function disconnectSource(source) {}
}
'''
PLASMA_IMPORT = "import org.kde.plasma.plasma5support as P5"


def read_defaults():
    defaults = {}
    for entry in ET.parse(ROOT / "src/contents/config/main.xml").findall(".//{*}entry"):
        name, kind = entry.attrib["name"], entry.attrib["type"]
        value = entry.find("{*}default").text or ""
        defaults[name] = (
            value.lower() == "true" if kind == "Bool" else int(value) if kind == "Int" else value
        )
    return defaults


def make_fixture(scenario):
    _, percentage, state, warning, status, _, values = scenario
    device = ""
    if percentage is not None:
        device = (
            "Device: /org/freedesktop/UPower/devices/ups_simulated\n"
            "  vendor: Demo Power\n  model: USB UPS\n  present: yes\n"
            f"  state: {state}\n  percentage: {percentage}%\n  warning-level: {warning}\n"
        )
    on_battery = "yes" if state == "discharging" else "no"
    return {
        "upower": (
            device + f"Daemon:\n  on-battery: {on_battery}\n  critical-action: PowerOff\n"
            "---POLICY---\nUsePercentageForPolicy=true\nPercentageLow=40\n"
            "PercentageCritical=20\nPercentageAction=10\n"
        ),
        "upowerDevices": "/org/freedesktop/UPower/devices/ups_simulated\n" if device else "",
        "hid": json.dumps(dict(values, status=status)),
        "nut": (
            "device.mfr: Demo Power\ndevice.model: USB UPS\nups.status: OL CHRG\n"
            f"battery.charge: {percentage}\nups.load: {DEMO['load']}\n"
            f"ups.realpower.nominal: {DEMO['rated']}\nups.realpower: 184\n"
            f"input.voltage: {DEMO['input']}\nbattery.voltage: {DEMO['battery'] / 100}\n"
            f"battery.runtime: {DEMO['runtime']}\n"
        ),
        "check": "USB permission required.",
    }


def prepare_preview(directory):
    contents = ROOT / "src/contents"
    view = shutil.copytree(contents / "ui", directory / "ui")
    shutil.copytree(contents / "icons", directory / "icons")
    mock = view / "PreviewDataSource"
    mock.mkdir()
    (mock / "DataSource.qml").write_text(DATA_SOURCE)
    for filename in ("configHardware.qml", "NutSettings.qml"):
        path = view / filename
        source = path.read_text()
        if PLASMA_IMPORT not in source:
            raise RuntimeError(f"Settings preview adapter needs updating: {filename}")
        source = source.replace(PLASMA_IMPORT, 'import "PreviewDataSource" as P5')
        if filename == "configHardware.qml":
            # Keep the full provider name visible in the offscreen Fusion style.
            source = source.replace("id: provider", "id: provider\n        implicitContentWidthPolicy: QQC2.ComboBox.WidestText")
        path.write_text(source)

    path = view / "main.qml"
    original = path.read_text()
    for required in (PLASMA_IMPORT, "PlasmoidItem {", "preferredRepresentation: fullRepresentation",
                     "    fullRepresentation: Rectangle {"):
        if required not in original:
            raise RuntimeError(f"Preview adapter needs updating: {required}")
    adapted = (
        original.replace(PLASMA_IMPORT, 'import "PreviewDataSource" as P5')
        .replace("import org.kde.plasma.plasmoid\n", "")
        .replace("PlasmoidItem {", "Item {", 1)
        .replace("    preferredRepresentation: fullRepresentation\n", "")
        .replace("Plasmoid.icon:", "readonly property url previewIcon:")
        .replace("Plasmoid.icon", "root.previewIcon")
        .replace("Plasmoid.configuration", "previewConfig")
        .replace("    fullRepresentation: Rectangle {", """    property alias previewContent: previewLoader.item
    Loader { id: previewLoader; anchors.fill: parent; sourceComponent: fullRepresentation }

    property Component fullRepresentation: Rectangle {""", 1)
    )
    path.write_text(adapted)
    return view


def wait(milliseconds):
    loop = QEventLoop()
    QTimer.singleShot(milliseconds, loop.quit)
    loop.exec()


def open_view(path, fixture, config, width, height):
    view = QQuickView()
    view.setColor(QColor("#eff0f1"))
    view.setResizeMode(QQuickView.ResizeMode.SizeRootObjectToView)
    view.rootContext().setContextProperty("previewFixture", fixture)
    view.rootContext().setContextProperty("previewConfig", config)
    view.resize(width, height)
    view.setSource(QUrl.fromLocalFile(str(path)))
    if view.status() != QQuickView.Status.Ready:
        raise RuntimeError("\n".join(error.toString() for error in view.errors()))
    view.show()
    return view


def save_image(view, path, title):
    wait(60)
    content = view.grabWindow()
    if content.isNull():
        raise RuntimeError("Qt returned an empty screenshot")
    image = QImage(content.width(), content.height() + 34, QImage.Format.Format_ARGB32)
    image.fill(QColor("#eff0f1"))
    painter = QPainter(image)
    painter.drawImage(0, 34, content)
    painter.setPen(QColor("#202428"))
    painter.setFont(QFont("Sans Serif", 9))
    painter.drawText(image.rect().adjusted(9, 0, -9, 34 - image.height()),
                     Qt.AlignmentFlag.AlignVCenter, f"SIMULATED · {title}")
    painter.end()
    if not image.save(str(path)):
        raise RuntimeError(f"Unable to save {path}")
    view.close()
    print(path)


def capture_widget(preview, path, scenario, defaults, *, nut=False):
    label, percentage, state, _, status, mode, _ = scenario
    config = dict(defaults, telemetryMode=mode)
    if nut:
        config.update(monitoringProvider=1, nutDevice="demo-ups")
    view = open_view(preview / "main.qml", make_fixture(scenario), config, 320, 700)
    item = view.rootObject()
    deadline = time.monotonic() + 3
    while time.monotonic() < deadline:
        fields = item.property("fields").toVariant()
        expected_reading = (not item.property("live") if percentage is None else
                           item.property("live") and fields.get("state") == state
                           and item.property("charge") == percentage)
        expected_provider = (
            item.property("monitoringSource") == "NUT" and item.property("realPowerValid")
            if nut else percentage is None or mode == 2 or item.property("hidStatus") == status
        )
        if expected_reading and expected_provider and not item.property("upowerBusy"):
            break
        wait(20)
    else:
        raise RuntimeError(f"Widget did not reach expected simulated state: {label}")
    content = item.property("previewContent")
    view.resize(320, int(content.property("implicitHeight")))
    save_image(view, path, label)


def capture_settings(preview, path, page, defaults):
    if page == "Hardware":
        defaults = dict(defaults, monitoringProvider=1, nutDevice="demo-ups")
    view = open_view(preview / f"config{page}.qml",
                     make_fixture(SCENARIOS["usb-permission-required"]), defaults, 520, 600)
    item = view.rootObject()
    for name, value in defaults.items():
        key = f"cfg_{name}"
        if item.metaObject().indexOfProperty(key) >= 0:
            item.setProperty(key, value)
    wait(70)
    view.resize(520, int(item.property("implicitHeight")) + 16)
    save_image(view, path, f"{page} settings")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "dist/screenshots-simulated")
    parser.add_argument("scenes", nargs="*", metavar="SCENE",
                        help="space-separated scene names (default: all)")
    args = parser.parse_args()
    scenes = args.scenes or list(SCENARIOS) + list(SETTINGS)
    for scene in scenes:
        if scene not in SCENARIOS and scene not in SETTINGS:
            parser.error(f"unknown scene {scene!r}; choose from {', '.join((*SCENARIOS, *SETTINGS))}")
    args.output.mkdir(parents=True, exist_ok=True)
    defaults = read_defaults()
    app = QGuiApplication([sys.argv[0]])
    with tempfile.TemporaryDirectory(prefix="ups-buddies-preview-") as directory:
        preview = prepare_preview(Path(directory))
        for scene in scenes:
            path = args.output.resolve() / f"{scene}.png"
            if scene in SCENARIOS:
                capture_widget(preview, path, SCENARIOS[scene], defaults, nut=scene == "nut-telemetry")
            else:
                capture_settings(preview, path, SETTINGS[scene], defaults)
    app.quit()


if __name__ == "__main__":
    main()
