import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import "usbPermissions.js" as UsbPermissions
import "nut.js" as Nut

PlasmoidItem {
    id: root
    Plasmoid.icon: Qt.resolvedUrl("../icons/ups-buddies.png").toString()
    preferredRepresentation: fullRepresentation
    property var fields: ({})
    property var policy: ({})
    property bool connected: false
    property color goodColor: "#27ae60"
    property color cautionColor: "#e69b35"
    property color badColor: "#e05252"
    property double lastSuccess: 0
    property double nowMs: Date.now()
    property int refreshInterval: Math.max(1, Math.min(60, Plasmoid.configuration.refreshInterval)) * 1000
    property int staleTimeout: Math.max(15000, refreshInterval * 3)
    property int telemetryMode: Plasmoid.configuration.telemetryMode < 0 ? (Plasmoid.configuration.showOutputLoad ? 0 : 2) : Plasmoid.configuration.telemetryMode
    property string hidStatus: "checking"
    property bool knownSupported: false
    property bool showOutputLoad: telemetryMode === 1 || (telemetryMode === 0 && knownSupported)
    property bool probeEnabled: !nutMode && telemetryMode !== 2 && live
    readonly property bool nutMode: Plasmoid.configuration.monitoringProvider === 1
    readonly property string nutDevice: Plasmoid.configuration.nutDevice
    readonly property string nutCommand: Nut.command(Plasmoid.configuration.nutHost, Plasmoid.configuration.nutPort, nutDevice)
    readonly property string basicCommand: nutMode ? nutCommand : command
    property int basicGeneration: 0
    property int pendingBasicGeneration: 0
    onBasicCommandChanged: {
        basicGeneration += 1
        resetBasic()
        Qt.callLater(refresh)
    }
    property bool chargeValid: live && /^\d+(?:\.\d+)?%$/.test(fields.percentage || "") && charge >= 0 && charge <= 100
    property string telemetryMessage: nutMode ? (live ? "" : upowerError || "UPS disconnected") : !live ? "UPS disconnected" : !hidLive ? "Checking extended telemetry…" : hidStatus === "permission_denied" ? "USB permission required" : hidStatus === "dependency_missing" ? "Extended telemetry requires Python 3" : hidStatus === "unsupported" ? "Extended telemetry unsupported" : hidStatus === "partial" ? "Some readings unavailable" : hidStatus === "available" ? "" : "Extended telemetry read failed"
    property int hidGeneration: 0
    property int pendingHidGeneration: 0
    property string upsIdentity: ""
    property string upowerError: ""
    property bool usbSetupBusy: false
    property bool usbSetupFailed: false

    P5.DataSource {
        id: usbSetupRunner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            root.usbSetupBusy = false
            root.usbSetupFailed = data["exit code"] !== 0
            root.refreshHid()
        }
    }

    onProbeEnabledChanged: {
        if (!probeEnabled) {
            hidGeneration += 1
            telemetry = ({})
            hidLast = 0
        }
    }
    property bool showPowerPolicy: !nutMode && Plasmoid.configuration.showPowerPolicy
    property int visualLow: Plasmoid.configuration.percentageLow
    property int visualCritical: Plasmoid.configuration.percentageCritical
    property int visualAction: Plasmoid.configuration.percentageAction
    property bool validThresholds: visualAction > 0 && visualAction < visualCritical && visualCritical < visualLow && visualLow <= 100
    property bool upowerBusy: false
    property bool stale: connected && lastSuccess > 0 && nowMs - lastSuccess >= staleTimeout
    property bool live: connected && !stale
    property string lastRead: "—"
    property string command: "LC_ALL=C timeout -k 1s 4s upower -d && printf '\\n---POLICY---\\n' && (cat /etc/UPower/UPower.conf 2>/dev/null || true)"
    property var telemetry: ({})
    property double hidLast: 0
    property bool hidBusy: false
    property bool hidLive: live && telemetryMode !== 2 && (nutMode || (hidLast > 0 && nowMs - hidLast < staleTimeout))
    property string hidPath: decodeURIComponent(Qt.resolvedUrl("../scripts/read-ups.py").toString().replace(/^file:\/\//, ""))
    property string hidCommand: "timeout -k 1s 4s python3 " + "'" + hidPath.replace(/'/g, "'\\''") + "'"
    property bool hidMonitoringActive: hidLive && (hidStatus === "available" || hidStatus === "partial")
    property string monitoringSource: nutMode ? "NUT" : hidMonitoringActive ? "UPower + USB HID" : "UPower"
    readonly property color separatorColor: "#424850"
    property bool loadValid: hidLive && typeof telemetry.load === "number"
    property bool realPowerValid: nutMode && hidLive && typeof telemetry.realPower === "number"
    property color loadColor: !loadValid ? normalColor : telemetry.load >= 90 ? badColor : telemetry.load >= 75 ? "#f97316" : telemetry.load >= 50 ? "#eab308" : goodColor
    function hidValue(key, divisor, decimals, suffix) {
        return hidLive && typeof telemetry[key] === "number" ? (telemetry[key] / divisor).toFixed(decimals) + suffix : "—"
    }
    function runtimeText() {
        if (!hidLive || typeof telemetry.runtime !== "number") return "—"
        return Math.floor(telemetry.runtime / 60) + "m " + Math.floor(telemetry.runtime % 60) + "s"
    }
    function refreshHid() {
        if (hidBusy || !probeEnabled) return
        hidBusy = true
        pendingHidGeneration = hidGeneration
        hidRunner.disconnectSource(hidCommand)
        hidRunner.connectSource(hidCommand)
    }
    property real charge: parseFloat(fields.percentage || "0")
    property color chargeColor: charge <= (validThresholds ? visualCritical : 20) ? root.badColor : charge <= (validThresholds ? visualLow : 40) ? root.cautionColor : root.goodColor
    property color warningColor: {
        if (!live) return normalColor
        switch (String(fields["warning-level"] || "").trim().toLowerCase()) {
        case "none": return goodColor
        case "replace battery":
        case "bypass":
        case "discharging":
        case "low": return cautionColor
        case "overload":
        case "shutdown pending":
        case "critical":
        case "action": return badColor
        default: return normalColor
        }
    }
    function pretty(value) {
        return value ? value.charAt(0).toUpperCase() + value.slice(1).replace(/-/g, " ") : "—"
    }
    function threshold(key) {
        let value = policy[key]
        return value !== undefined && value !== "" && isFinite(Number(value)) ? Number(value) + "%" : "—"
    }
    property string powerSource: !live ? "—" : nutMode ? (fields["on-battery"] === "yes" ? "Battery" : fields["on-battery"] === "no" ? "AC mains" : "Unknown") : fields.state === "discharging" ? "Battery" : fields.state === "charging" || fields.state === "fully-charged" ? "AC mains" : fields["on-battery"] === "yes" ? "Battery" : fields["on-battery"] === "no" ? "AC mains" : "Unknown"
    property color normalColor: "#e6e9ed"
    function resetBasic() {
        connected = false
        lastSuccess = 0
        lastRead = "—"
        upowerError = ""
        fields = ({})
        policy = ({})
        upsIdentity = ""
        knownSupported = false
        telemetry = ({})
        hidLast = 0
        hidGeneration += 1
    }

    function refresh() {
        if (upowerBusy) return
        if (!basicCommand) {
            upowerError = "Configure NUT in Hardware"
            return
        }
        upowerBusy = true
        pendingBasicGeneration = basicGeneration
        runner.connectSource(basicCommand)
    }

    function markBasicRead() {
        lastSuccess = Date.now()
        nowMs = lastSuccess
        lastRead = Qt.formatTime(new Date(), "HH:mm:ss")
    }

    function parseNut(output) {
        const readings = Nut.read(output, nutDevice)
        if (!readings) {
            resetBasic()
            upowerError = "NUT returned no telemetry"
            return
        }
        fields = readings.fields
        telemetry = readings.telemetry
        knownSupported = Object.keys(telemetry).length > 0
        connected = true
        markBasicRead()
    }

    function parse(output) {
        let sections = output.split("---POLICY---")
        let devices = sections[0].split(/^Device:\s*/m)
        let ups = devices.find(s => s.trim().startsWith("/org/freedesktop/UPower/devices/ups_"))
        let data = {}
        if (ups) {
            for (let line of ups.split("\n")) {
                let m = line.match(/^\s*([a-z][a-z -]*):\s*(.*?)\s*$/)
                if (m) data[m[1]] = m[2]
            }
        }
        let daemon = sections[0].split(/^Daemon:\s*$/m).pop()
        for (let line of daemon.split("\n")) {
            let m = line.match(/^\s*(on-battery|critical-action):\s*(.*?)\s*$/)
            if (m) data[m[1]] = m[2]
        }
        let p = {}
        for (let line of (sections[1] || "").split("\n")) {
            let m = line.match(/^\s*([A-Za-z]+)\s*=\s*([^#;]+?)\s*$/)
            if (m) p[m[1]] = m[2]
        }
        const identity = ups && data.present !== "no" ? ups.trim().split(/\s+/)[0] : ""
        if (identity !== upsIdentity) {
            upsIdentity = identity
            hidGeneration += 1
            knownSupported = false
            hidLast = 0
            telemetry = ({})
        }
        fields = data
        policy = p
        connected = identity !== ""
        if (connected) markBasicRead()
    }
    P5.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            root.upowerBusy = false
            if (root.pendingBasicGeneration !== root.basicGeneration) {
                root.refresh()
                return
            }
            const code = data["exit code"]
            if (root.nutMode) {
                if (code === 0) {
                    root.upowerError = ""
                    root.parseNut(data.stdout || "")
                } else {
                    root.resetBasic()
                    root.upowerError = Nut.error(code)
                }
                return
            }
            root.upowerError = code === 127 ? "UPower or timeout unavailable" : code === 0 ? "" : "UPower read failed"
            if (code === 0) root.parse(data.stdout || "")
            else {
                root.connected = false
                root.fields = ({})
                root.policy = ({})
            }
        }
    }
    P5.DataSource {
        id: hidRunner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            root.hidBusy = false
            if (!root.probeEnabled || root.pendingHidGeneration !== root.hidGeneration) {
                root.refreshHid()
                return
            }
            const code = data["exit code"]
            let result = {status: code === 127 ? "dependency_missing" : "read_failed"}
            if (code === 0) {
                try {
                    const parsed = JSON.parse(data.stdout || "{}")
                    if (parsed && ["available", "partial", "unsupported", "permission_denied",
                                   "read_failed", "disconnected"].includes(parsed.status)) {
                        result = {status: parsed.status}
                        if (parsed.status === "available" || parsed.status === "partial") {
                            for (const key of ["load", "rated", "input", "battery", "runtime"]) {
                                if (typeof parsed[key] === "number" && isFinite(parsed[key])) {
                                    result[key] = parsed[key]
                                }
                            }
                            if (Object.keys(result).length === 1) result.status = "read_failed"
                        }
                    }
                } catch (e) {
                    // Keep the read_failed result for malformed helper output.
                }
            }
            root.telemetry = result
            root.hidStatus = result.status
            if (root.hidStatus === "unsupported") root.knownSupported = false
            else if (["available", "partial", "permission_denied", "dependency_missing"].includes(root.hidStatus)) root.knownSupported = true
            root.hidLast = Date.now()
            root.nowMs = root.hidLast
        }
    }
    Timer { interval: root.refreshInterval; running: root.probeEnabled; repeat: true; triggeredOnStart: true; onTriggered: root.refreshHid() }
    Timer { interval: root.refreshInterval; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.nowMs = Date.now() }
    function upsIdentityLabel(vendor, model, customBrand) {
        const label = customBrand.trim()
        if (label && vendor && model.toLowerCase().startsWith(vendor.toLowerCase() + " ")) {
            model = model.slice(vendor.length).trim()
        }
        const brand = label || vendor
        if (!brand || model.toLowerCase().startsWith(brand.toLowerCase())) {
            return model || "UPS"
        }
        return brand + " " + (model || "UPS")
    }

    fullRepresentation: Rectangle {
        color: "#252b33"
        radius: 8
        Layout.minimumWidth: 18 * 13
        // Plasma rechecks width hints when the content height changes.
        // Keep the preferred width at the minimum so a narrower manual resize is respected.
        Layout.preferredWidth: Layout.minimumWidth
        implicitHeight: Math.ceil(content.implicitHeight + 24)
        Layout.minimumHeight: implicitHeight
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        ColumnLayout {
            id: content
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 6
            Text {
                visible: Plasmoid.configuration.showUpsIdentity
                color: root.normalColor
                Layout.fillWidth: true
                text: root.live ? root.upsIdentityLabel(root.fields.vendor || "", root.fields.model || "",
                                                       Plasmoid.configuration.upsBrandLabel) : "UPS unavailable"
                textFormat: Text.PlainText
                elide: Text.ElideRight
                opacity: 0.75
            }
            RowLayout {
                Text { text: root.chargeValid ? root.fields.percentage : "—"; font.pointSize: 27; font.bold: true; color: root.chargeValid ? root.chargeColor : root.normalColor }
                Item { Layout.fillWidth: true }
                Item {
                    Layout.preferredWidth: 18 * 3
                    Layout.preferredHeight: 18 * 1.6
                    Rectangle {
                        id: batteryBody
                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 6; height: parent.height - 4
                        radius: 4; color: "transparent"; border.width: 2; border.color: root.chargeValid ? root.chargeColor : root.normalColor
                        Rectangle {
                            x: 4; y: 4; height: parent.height - 8; radius: 2
                            width: (parent.width - 8) * (root.chargeValid ? root.charge/100 : 0)
                            color: root.chargeColor
                        }
                    }
                    Rectangle { anchors.left: batteryBody.right; anchors.verticalCenter: parent.verticalCenter; width: 4; height: batteryBody.height * 0.4; radius: 1; color: batteryBody.border.color }
                    Text {
                        anchors.centerIn: batteryBody
                        text: "⚡"; color: "#ffffff"; font.pixelSize: 15
                        visible: root.live && root.fields.state === "charging"
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: root.normalColor; opacity: 0.85
                Rectangle { anchors.fill: parent; radius: 4; color: "#343b45" }
                Rectangle { width: parent.width * (root.chargeValid ? root.charge/100 : 0); height: parent.height; radius: 4; color: root.chargeColor }
            }
            Repeater {
                model: [
                    ["Power source", root.powerSource, root.powerSource === "AC mains" ? root.goodColor : root.powerSource === "Battery" ? root.cautionColor : root.normalColor, Plasmoid.configuration.showPowerSource],
                    ["Battery status", root.live ? root.pretty(root.fields.state) : "—", root.normalColor, Plasmoid.configuration.showBatteryStatus],
                    ["Communication", root.stale ? "Stale data" : root.live ? "Connected" : root.upowerError || "Disconnected", root.stale ? root.cautionColor : root.live ? root.goodColor : root.badColor, Plasmoid.configuration.showCommunication],
                    ["Warning", root.live ? root.pretty(root.fields["warning-level"]) : "—", root.warningColor, Plasmoid.configuration.showWarning]
                ]
                delegate: RowLayout {
                    required property var modelData
                    visible: modelData[3] !== false
                    Layout.fillWidth: true
                    Text { color: root.normalColor; text: modelData[0]; opacity: 0.8; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: modelData[1]; font.bold: true; color: modelData[2] }
                }
            }
            ColumnLayout {
                visible: root.showOutputLoad
                Layout.fillWidth: true
                spacing: 6
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.separatorColor }
                Text { color: root.normalColor; text: "Extended telemetry"; font.bold: true }
                RowLayout {
                    visible: root.telemetryMode === 1 || root.loadValid || root.realPowerValid
                    Layout.fillWidth: true
                    Text { color: root.normalColor; font.pointSize: 22; font.bold: true; text: root.realPowerValid ? Math.round(root.telemetry.realPower) + " W" : root.loadValid && typeof root.telemetry.rated === "number" ? "~" + Math.round(root.telemetry.load * root.telemetry.rated / 100) + " W" : "—" }
                    Item { Layout.fillWidth: true }
                    Text { color: root.loadColor; font.pointSize: 18; font.bold: true; text: root.loadValid ? root.telemetry.load + "%" : "—" }
                }
                Rectangle {
                    visible: root.telemetryMode === 1 || root.loadValid
                    Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: "#343b45"
                    Rectangle { height: parent.height; width: parent.width * (root.loadValid ? Math.min(1, root.telemetry.load / 100) : 0); radius: 4; color: root.loadColor }
                }
                RowLayout {
                    visible: root.telemetryMode === 1 || root.loadValid
                    Layout.fillWidth: true
                    Text { color: root.normalColor; opacity: 0.65; text: root.loadValid ? "0 W" : "—"; font.pointSize: 9 }
                    Item { Layout.fillWidth: true }
                    Text { color: root.normalColor; opacity: 0.65; text: root.hidValue("rated", 1, 0, " W"); font.pointSize: 9 }
                }
                Repeater {
                    model: [
                        ["Rated output", root.hidValue("rated", 1, 0, " W"), Plasmoid.configuration.showRatedOutput],
                        ["Input voltage", root.hidValue("input", 1, 1, " V"), Plasmoid.configuration.showInputVoltage],
                        ["Battery voltage", root.hidValue("battery", 100, 2, " V"), Plasmoid.configuration.showBatteryVoltage],
                        ["Estimated runtime", root.runtimeText(), Plasmoid.configuration.showEstimatedRuntime]
                    ]
                    delegate: RowLayout {
                        visible: modelData[2] && (root.telemetryMode === 1 || modelData[1] !== "—")
                        required property var modelData
                        Layout.fillWidth: true
                        Text { color: root.normalColor; opacity: 0.8; text: modelData[0]; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { color: root.normalColor; font.bold: true; text: modelData[1] }
                    }
                }
                Text { visible: root.telemetryMessage !== ""; color: root.cautionColor; Layout.fillWidth: true; wrapMode: Text.Wrap; text: root.telemetryMessage; font.pointSize: 9 }
                Rectangle {
                    visible: !root.nutMode && root.live && root.hidLive && root.hidStatus === "permission_denied"
                    Layout.fillWidth: true; Layout.preferredHeight: 32; radius: 4; color: "#424850"
                    opacity: root.usbSetupBusy ? 0.65 : 1
                    Text { anchors.centerIn: parent; text: "Set up USB permissions"; color: root.normalColor }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.usbSetupBusy
                        onClicked: {
                            root.usbSetupBusy = true
                            root.usbSetupFailed = false
                            const script = Qt.resolvedUrl("../scripts/setup-usb-permissions.sh")
                            usbSetupRunner.connectSource(UsbPermissions.launchCommand(script, "add"))
                        }
                    }
                }
                Text {
                    visible: !root.nutMode && root.hidLive && root.hidStatus === "permission_denied" && root.usbSetupFailed
                    Layout.fillWidth: true
                    text: "USB setup did not complete. Check Konsole or the Hardware settings."
                    color: root.cautionColor
                    font.pointSize: 9
                    wrapMode: Text.WordWrap
                }
            }
            ColumnLayout {
                visible: root.showPowerPolicy
                Layout.fillWidth: true
                spacing: 6
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.separatorColor }
                Text { color: root.normalColor; text: "Power policy"; font.bold: true }
                Repeater {
                    model: [
                        ["UPower low battery", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageLow") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                        ["UPower critical battery", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageCritical") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                        ["UPower shutdown threshold", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageAction") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                        ["Critical action", root.live ? (root.fields["critical-action"] || "—") : "—", root.normalColor]
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text { color: root.normalColor; text: modelData[0]; opacity: 0.8; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { text: modelData[1]; font.bold: true; color: modelData[2] }
                    }
                }
            }
            Rectangle {
                visible: footer.visible
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: root.separatorColor
            }
            ColumnLayout {
                id: footer
                visible: titleLine.text.length > 0 || Plasmoid.configuration.showMonitoringSource
                Layout.fillWidth: true
                spacing: 0

                RowLayout {
                    visible: titleLine.text.length > 0
                    Layout.fillWidth: true
                    spacing: 4
                    Image {
                        visible: Plasmoid.configuration.showWidgetTitle
                        source: Plasmoid.icon
                        sourceSize.width: 32
                        sourceSize.height: 32
                        fillMode: Image.PreserveAspectFit
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        Layout.alignment: Qt.AlignTop
                    }
                    Text {
                        id: titleLine
                        text: [
                            Plasmoid.configuration.showWidgetTitle ? "UPS Buddies" : "",
                            Plasmoid.configuration.showLastRead ? "Last read: " + root.lastRead : ""
                        ].filter(Boolean).join(" · ")
                        color: root.normalColor
                        opacity: 0.65
                        font.pointSize: 9
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }
                }
                Text {
                    visible: Plasmoid.configuration.showMonitoringSource
                    text: "Monitoring source: " + root.monitoringSource
                    color: root.normalColor
                    opacity: 0.65
                    font.pointSize: 9
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
