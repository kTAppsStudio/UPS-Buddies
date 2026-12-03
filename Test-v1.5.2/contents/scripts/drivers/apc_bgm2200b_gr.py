import os
import fcntl

def read_feature(fd, report, size):
    buf = bytearray(size + 1)
    buf[0] = report
    request = (3 << 30) | (len(buf) << 16) | (ord("H") << 8) | 7
    count = fcntl.ioctl(fd, request, buf, True)
    if count != len(buf) or buf[0] != report:
        raise OSError("Unexpected HID response")
    return int.from_bytes(buf[1:], "little")


def read(device):
    result = {}
    try:
        fd = os.open(device, os.O_RDONLY | os.O_CLOEXEC)
    except PermissionError:
        return {'status': 'permission_denied'}
    except OSError:
        return {'status': 'read_failed'}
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
    return dict(result, status='available' if len(result) == 5 else 'partial' if result else 'read_failed')

