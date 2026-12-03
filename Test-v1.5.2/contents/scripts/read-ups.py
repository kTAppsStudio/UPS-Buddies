#!/usr/bin/env python3
import os
import fcntl
import json
from pathlib import Path


from drivers.apc_bgm2200b_gr import read

def main():
    result = {}
    devices = []
    for path in Path('/sys/class/hidraw').glob('hidraw*'):
        try:
            info = dict(line.split('=', 1) for line in (path / 'device/uevent').read_text().splitlines() if '=' in line)
            if info.get('HID_ID', '').upper() == '0003:0000051D:00000002' and 'BGM2200B-GR' in info.get('HID_NAME', ''):
                devices.append(path.name)
        except OSError:
            continue
    if len(devices) != 1:
        return {'status': 'unsupported' if not devices else 'read_failed'}
    return read('/dev/' + devices[0])


if __name__ == '__main__':
    print(json.dumps(main()))
