import importlib.util
import pathlib
import tempfile
import unittest
from unittest.mock import patch


SCRIPT = pathlib.Path(__file__).parents[1] / "contents/scripts/read-ups.py"
SPEC = importlib.util.spec_from_file_location("ups_discovery", SCRIPT)
ups = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ups)

LOAD_DESCRIPTOR = bytes.fromhex(
    "05 84 09 04 a1 01 09 16 a1 00 85 71 09 35 75 08 95 01 "
    "15 00 25 64 65 00 55 00 b1 a2 c0 c0"
)
UPOWER_PATH = "/org/freedesktop/UPower/devices/ups_usb"


class DiscoveryTests(unittest.TestCase):
    def test_bad_descriptor_does_not_hide_compatible_interface(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = pathlib.Path(tmp)
            interface = directory / "usb-interface"
            interface.mkdir()
            (interface / "bInterfaceNumber").touch()
            native_path = interface / "usbmisc" / "hiddev0"
            native_path.parent.mkdir()
            native_path.touch()
            raw_devices = []

            for index, blob in enumerate((b"\xfe", LOAD_DESCRIPTOR)):
                device = interface / f"hid-{index}"
                device.mkdir()
                (device / "report_descriptor").write_bytes(blob)
                raw = directory / f"hidraw{index}"
                raw.mkdir()
                (raw / "device").symlink_to(device)
                raw_devices.append(raw)

            # UPower reports a /sys path. Match that input shape without real sysfs.
            class SysfsPath(type(directory)):
                def resolve(self, *args, **kwargs):
                    if str(self) == "/sys/fixtures/hiddev0":
                        return native_path
                    return super().resolve(*args, **kwargs)

            with patch.object(ups, "Path", SysfsPath), patch.object(
                SysfsPath, "glob", return_value=raw_devices
            ), patch.object(
                ups.subprocess, "check_output",
                side_effect=[UPOWER_PATH, "native-path: /sys/fixtures/hiddev0"],
            ):
                raw, capabilities, status = ups.discover()

            self.assertEqual(raw, raw_devices[1])
            self.assertEqual(set(capabilities), {"load"})
            self.assertEqual(status, "available")

    def test_no_ups(self):
        with patch.object(ups.subprocess, "check_output", return_value=""):
            self.assertEqual(ups.discover(), (None, {}, "disconnected"))

    def test_denied_access_preserves_capabilities(self):
        with patch.object(
            ups, "discover",
            return_value=(pathlib.Path("hidraw0"), {"load": {}}, "available"),
        ), patch.object(ups.os, "open", side_effect=PermissionError):
            self.assertEqual(
                ups.main(), {"capabilities": ["load"], "status": "permission_denied"}
            )
