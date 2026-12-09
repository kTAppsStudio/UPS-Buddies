import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).parents[1] / "contents/scripts/setup-usb-permissions.sh"
RULE = (
    'SUBSYSTEM=="hidraw", IMPORT{builtin}="usb_id", ATTRS{idVendor}=="1234", '
    'ATTRS{idProduct}=="abcd", ENV{ID_USB_INTERFACE_NUM}=="00", TAG+="uaccess"\n'
)


class UsbPermissionsTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        directory = Path(temporary.name)
        self.rules = directory / "rules"
        self.rules.mkdir()
        self.rules.chmod(0o755)
        self.rule = self.rules / "70-ups-buddies.rules"
        self.calls = directory / "calls"
        self.script = directory / SCRIPT.name
        sudo = directory / "sudo"
        sudo.write_text(
            '#!/bin/bash\n'
            'printf "%s\\n" "$*" >> "$USB_TEST_CALLS"\n'
            'case "$1" in\n'
            '  -v|*/udevadm) exit 0 ;;\n'
            '  /usr/bin/mktemp|/usr/bin/tee|/usr/bin/chmod|/usr/bin/ln|/usr/bin/rm) exec "$@" ;;\n'
            '  *) exit 99 ;;\n'
            'esac\n'
        )
        sudo.chmod(0o755)
        udevadm = directory / "udevadm"
        udevadm.touch(mode=0o755)
        upower = directory / "upower"
        upower.touch(mode=0o755)
        (directory / "read-ups.py").write_text(f"print({RULE!r}, end='')\n")
        # Run the production branches with a temporary rule directory and no real sudo.
        self.script.write_text(
            SCRIPT.read_text()
            .replace("(( EUID == 0 ))", "false")
            .replace("rules_dir=/etc/udev/rules.d", f'rules_dir="{self.rules}"')
            .replace("$owner == 0", "$owner == $EUID")
            .replace("/usr/bin/sudo", str(sudo))
            .replace("/usr/bin/udevadm", str(udevadm))
        )
        self.env = dict(os.environ, PATH=f"{directory}:{os.environ['PATH']}", USB_TEST_CALLS=str(self.calls))

    def run_action(self, action, answer="y"):
        return subprocess.run(
            ["bash", str(self.script), action], input=f"{answer}\n", text=True,
            capture_output=True, env=self.env, timeout=5,
        )

    def test_confirmed_add_and_remove(self):
        for action in ("add", "add", "remove"):
            result = self.run_action(action)
            self.assertEqual(result.returncode, 0, result.stderr)
            if action == "add":
                self.assertEqual(
                    self.rule.read_text(),
                    "# Managed by UPS Buddies (com.ktapps.upsbuddies)\n" + RULE,
                )
                self.assertEqual(self.rule.stat().st_mode & 0o777, 0o644)
        self.assertFalse(self.rule.exists())
        self.assertEqual(list(self.rules.iterdir()), [])

    def test_decline_skips_sudo(self):
        result = self.run_action("add", "n")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.calls.exists())
        self.assertFalse(self.rule.exists())

    def test_existing_foreign_rule_is_preserved(self):
        self.rule.write_text("# an unrelated rule\n")
        for action in ("add", "remove"):
            self.assertNotEqual(self.run_action(action).returncode, 0)
        self.assertEqual(self.rule.read_text(), "# an unrelated rule\n")
        self.assertFalse(self.calls.exists())

    def test_remove_legacy_rule_for_current_device(self):
        self.rule.write_text(RULE)
        self.rule.chmod(0o644)
        declined = self.run_action("remove", "n")
        self.assertIn("older unmarked rule matches", declined.stdout)
        self.assertFalse(self.calls.exists())
        self.assertEqual(self.rule.read_text(), RULE)
        removed = self.run_action("remove")
        self.assertEqual(removed.returncode, 0, removed.stderr)
        self.assertFalse(self.rule.exists())

    def test_legacy_rule_for_other_device_is_preserved(self):
        other_rule = RULE.replace('idProduct}=="abcd"', 'idProduct}=="ff00"')
        self.rule.write_text(other_rule)
        self.rule.chmod(0o644)
        self.assertNotEqual(self.run_action("remove").returncode, 0)
        self.assertEqual(self.rule.read_text(), other_rule)
        self.assertFalse(self.calls.exists())

    def test_symlink_is_preserved(self):
        foreign = self.rules.parent / "foreign"
        foreign.write_text("# an unrelated rule\n")
        self.rule.symlink_to(foreign)
        for action in ("add", "remove"):
            self.assertNotEqual(self.run_action(action).returncode, 0)
        self.assertTrue(self.rule.is_symlink())
        self.assertEqual(foreign.read_text(), "# an unrelated rule\n")
        self.assertFalse(self.calls.exists())
