function server(host, port) {
    host = host.trim()
    if (host.startsWith("[") && host.endsWith("]"))
        host = host.slice(1, -1)

    const ipv6 = host.includes(":") && /^[0-9a-fA-F:.]+$/.test(host)
    const hostname = /^[a-zA-Z0-9][a-zA-Z0-9.-]{0,252}$/.test(host)
    if ((!ipv6 && !hostname) || !Number.isInteger(port) || port < 1 || port > 65535)
        return ""
    return (ipv6 ? "[" + host + "]" : host) + ":" + port
}

function validUps(name) {
    return /^[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,127}$/.test(name)
}

function quote(value) {
    return "'" + value.replace(/'/g, "'\\''") + "'"
}

function command(host, port, name) {
    const target = server(host, port)
    if (!target || (name !== undefined && !validUps(name)))
        return ""
    return "LC_ALL=C timeout -k 1s 4s upsc "
        + (name === undefined ? "-l " + quote(target) : quote(name + "@" + target))
}

function read(output, name) {
    const values = Object.create(null)
    for (const line of output.split("\n")) {
        const match = /^([a-z0-9_.-]+):\s*(.*?)\s*$/.exec(line)
        if (match) values[match[1]] = match[2]
    }
    if (!Object.keys(values).length) return null

    const flags = (values["ups.status"] || "").split(/\s+/)
    const fields = {
        vendor: values["device.mfr"] || values["ups.mfr"] || "",
        model: values["device.model"] || values["ups.model"] || name,
        state: flags.includes("CHRG") ? "charging"
             : flags.includes("DISCHRG") || flags.includes("OB") ? "discharging" : "",
        "on-battery": flags.includes("OB") ? "yes" : flags.includes("OL") ? "no" : "",
        "warning-level": flags.includes("FSD") ? "shutdown pending"
                       : flags.includes("LB") ? "low"
                       : flags.includes("RB") ? "replace battery"
                       : flags.includes("OVER") ? "overload"
                       : flags.includes("BYPASS") ? "bypass"
                       : flags[0] ? "none" : ""
    }
    const charge = number(values["battery.charge"], 100)
    if (charge !== undefined) fields.percentage = values["battery.charge"] + "%"

    const telemetry = {}
    const measurements = [
        ["load", "ups.load", 1000, 1],
        ["realPower", "ups.realpower", Number.MAX_VALUE, 1],
        ["rated", "ups.realpower.nominal", Number.MAX_VALUE, 1],
        ["input", "input.voltage", Number.MAX_VALUE, 1],
        ["battery", "battery.voltage", Number.MAX_VALUE / 100, 100],
        ["runtime", "battery.runtime", Number.MAX_VALUE, 1]
    ]
    for (const [key, variable, max, scale] of measurements) {
        const value = number(values[variable], max)
        if (value !== undefined) telemetry[key] = value * scale
    }
    return { fields, telemetry }
}

function number(value, max) {
    if (!/^\d+(?:\.\d+)?$/.test(value || "")) return undefined
    const numeric = Number(value)
    return numeric <= max ? numeric : undefined
}

function error(code) {
    if (code === 127) return "NUT client missing"
    if (code === 124 || code === 137) return "NUT connection timed out"
    return "NUT read failed"
}

const checkClient = "bash -c " + quote(
    'type -P upsc >/dev/null && exit 0; '
    + '[[ -x /usr/bin/apt && -x /usr/bin/dpkg && -x /usr/bin/sudo && -x /usr/bin/konsole ]] && exit 10; exit 11'
)
const installClient = "/usr/bin/konsole --separate --hold -e /bin/bash -c "
    + quote("/usr/bin/sudo /usr/bin/apt install nut-client")
