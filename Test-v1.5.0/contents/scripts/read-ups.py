#!/usr/bin/env python3
import os
import fcntl
import json
from pathlib import Path


def read_feature(fd, report, size):
    buf = bytearray(size + 1)
    buf[0] = report
    request = (3 << 30) | (len(buf) << 16) | (ord("H") << 8) | 7
    count = fcntl.ioctl(fd, request, buf, True)
    if count != len(buf) or buf[0] != report:
        raise OSError("Unexpected HID response")
    return int.from_bytes(buf[1:], "little")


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
        return {'error': 'UPS not found' if not devices else 'Multiple UPS devices'}
    try:
        fd = os.open('/dev/' + devices[0], os.O_RDONLY | os.O_CLOEXEC)
    except PermissionError:
        return {'error': 'HID permission denied'}
    except OSError:
        return {'error': 'HID unavailable'}
    try:
        for name, report, size, maximum in [('load', 0x50, 1, 100), ('rated', 0x52, 2, 65534), ('input', 0x31, 2, 65534), ('battery', 0x26, 2, 65534), ('runtime', 0x0F, 2, 65534)]:
            try:
                value = read_feature(fd, report, size)
                if value <= maximum and (name != 'rated' or value > 0):
                    result[name] = value
            except OSError:
                pass
    finally:
        os.close(fd)
    return result or {'error': 'HID read failed'}


if __name__ == '__main__':
    print(json.dumps(main()))
