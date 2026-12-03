import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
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
    property bool showOutputLoad: Plasmoid.configuration.showOutputLoad
    property bool showPowerPolicy: Plasmoid.configuration.showPowerPolicy
    property int visualLow: Plasmoid.configuration.percentageLow
    property int visualCritical: Plasmoid.configuration.percentageCritical
    property int visualAction: Plasmoid.configuration.percentageAction
    property bool validThresholds: visualAction > 0 && visualAction < visualCritical && visualCritical < visualLow && visualLow <= 100
    property bool upowerBusy: false
    property bool stale: lastSuccess > 0 && nowMs - lastSuccess >= staleTimeout
    property bool live: connected && !stale
    property string lastRead: "—"
    property string command: "LC_ALL=C timeout -k 1s 4s upower -d && printf '\\n---POLICY---\\n' && (cat /etc/UPower/UPower.conf 2>/dev/null || true)"
    property var telemetry: ({})
    property double hidLast: 0
    property bool hidBusy: false
    property bool hidLive: hidLast > 0 && nowMs - hidLast < staleTimeout
    property string hidPath: decodeURIComponent(Qt.resolvedUrl("../scripts/read-ups.py").toString().replace(/^file:\/\//, ""))
    property string hidCommand: "timeout -k 1s 4s python3 " + "'" + hidPath.replace(/'/g, "'\\''") + "'"
    property bool loadValid: hidLive && typeof telemetry.load === "number"
    property color loadColor: !loadValid ? normalColor : telemetry.load >= 90 ? badColor : telemetry.load >= 75 ? "#f97316" : telemetry.load >= 50 ? "#eab308" : goodColor
    function hidValue(key, divisor, decimals, suffix) {
        return hidLive && typeof telemetry[key] === "number" ? (telemetry[key] / divisor).toFixed(decimals) + suffix : "—"
    }
    function runtimeText() {
        if (!hidLive || typeof telemetry.runtime !== "number") return "—"
        return Math.floor(telemetry.runtime / 60) + "m " + (telemetry.runtime % 60) + "s"
    }
    function refreshHid() {
        if (hidBusy || !showOutputLoad) return
        hidBusy = true
        hidRunner.disconnectSource(hidCommand)
        hidRunner.connectSource(hidCommand)
    }
    property real charge: parseFloat(fields.percentage || "0")
    property color chargeColor: charge <= (validThresholds ? visualCritical : 20) ? root.badColor : charge <= (validThresholds ? visualLow : 40) ? root.cautionColor : root.goodColor
    property color warningColor: {
        if (!live) return normalColor
        switch (String(fields["warning-level"] || "").trim().toLowerCase()) {
        case "none": return goodColor
        case "discharging":
        case "low": return cautionColor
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
    property string powerSource: !live ? "—" : fields.state === "discharging" ? "Battery" : fields.state === "charging" || fields.state === "fully-charged" ? "AC mains" : fields["on-battery"] === "yes" ? "Battery" : fields["on-battery"] === "no" ? "AC mains" : "Unknown"
    property color normalColor: "#e6e9ed"
    function refresh() {
        if (upowerBusy) return
        upowerBusy = true
        runner.disconnectSource(command)
        runner.connectSource(command)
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
        fields = data; policy = p; connected = !!ups && data.present === "yes" && !!data.percentage
        if (connected) {
            lastSuccess = Date.now()
            nowMs = lastSuccess
            lastRead = Qt.formatTime(new Date(), "HH:mm:ss")
        }
    }
    P5.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            root.upowerBusy = false
            if (data["exit code"] === 0) root.parse(data.stdout || "")
            else { root.connected = false; root.fields = ({}) }
        }
    }
    P5.DataSource {
        id: hidRunner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            root.hidBusy = false
            try {
                root.telemetry = data["exit code"] === 0 ? JSON.parse(data.stdout || "{}") : ({error: "HID read failed"})
            } catch (e) { root.telemetry = ({error: "Invalid HID data"}) }
            root.hidLast = Date.now()
            root.nowMs = root.hidLast
        }
    }
    Timer { interval: root.refreshInterval; running: root.showOutputLoad; repeat: true; triggeredOnStart: true; onTriggered: root.refreshHid() }
    Timer { interval: root.refreshInterval; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.nowMs = Date.now() }
    fullRepresentation: Rectangle {
        color: "#252b33"
        radius: 8
        Layout.minimumWidth: 18 * 13
        Layout.minimumHeight: content.implicitHeight + 24
        Layout.preferredWidth: 18 * 17
        Layout.preferredHeight: content.implicitHeight + 24
        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6
            Text { color: root.normalColor; text: "UPS Buddies"; font.bold: true; font.pointSize: 13 }
            Text { color: root.normalColor; Layout.fillWidth: true; text: root.live ? (root.fields.vendor && !(root.fields.model || "").toLowerCase().startsWith(root.fields.vendor.toLowerCase()) ? root.fields.vendor + " " : "") + (root.fields.model || "UPS") : "UPS unavailable"; elide: Text.ElideRight; opacity: 0.75 }
            RowLayout {
                Text { text: root.live ? root.fields.percentage : "—"; font.pointSize: 27; font.bold: true; color: root.live ? root.chargeColor : root.normalColor }
                Item { Layout.fillWidth: true }
                Item {
                    Layout.preferredWidth: 18 * 3
                    Layout.preferredHeight: 18 * 1.6
                    Rectangle {
                        id: batteryBody
                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 6; height: parent.height - 4
                        radius: 4; color: "transparent"; border.width: 2; border.color: root.live ? root.chargeColor : root.normalColor
                        Rectangle {
                            x: 4; y: 4; height: parent.height - 8; radius: 2
                            width: (parent.width - 8) * (root.live ? Math.max(0, Math.min(100, root.charge))/100 : 0)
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
                Rectangle { width: parent.width * (root.live ? Math.max(0, Math.min(100, root.charge))/100 : 0); height: parent.height; radius: 4; color: root.chargeColor }
            }
            Repeater {
                model: [
                    ["Power source", root.powerSource, root.powerSource === "AC mains" ? root.goodColor : root.powerSource === "Battery" ? root.cautionColor : root.normalColor],
                    ["Battery status", root.live ? root.pretty(root.fields.state) : "—", root.normalColor],
                    ["Communication", root.stale ? "Stale data" : root.live ? "Connected" : "Disconnected", root.stale ? root.cautionColor : root.live ? root.goodColor : root.badColor],
                    ["Warning", root.live ? root.pretty(root.fields["warning-level"]) : "—", root.warningColor]
                ].concat(root.showPowerPolicy ? [
                    ["UPower low battery", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageLow") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                    ["UPower critical battery", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageCritical") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                    ["UPower shutdown threshold", root.policy.UsePercentageForPolicy === "true" ? root.threshold("PercentageAction") : root.policy.UsePercentageForPolicy === "false" ? "Time policy" : "—", root.normalColor],
                    ["Critical action", root.live ? (root.fields["critical-action"] || "—") : "—", root.normalColor]
                ] : [])
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text { color: root.normalColor; text: modelData[0]; opacity: 0.8; Layout.fillWidth: true; elide: Text.ElideRight }
                    Text { text: modelData[1]; font.bold: true; color: modelData[2] }
                }
            }
            ColumnLayout {
                visible: root.showOutputLoad
                Layout.fillWidth: true
                spacing: 6
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#424850" }
                Text { color: root.normalColor; text: "Output load"; font.bold: true }
                RowLayout {
                    Layout.fillWidth: true
                    Text { color: root.normalColor; font.pointSize: 22; font.bold: true; text: root.loadValid && typeof root.telemetry.rated === "number" ? "~" + Math.round(root.telemetry.load * root.telemetry.rated / 100) + " W" : "— W" }
                    Item { Layout.fillWidth: true }
                    Text { color: root.loadColor; font.pointSize: 18; font.bold: true; text: root.loadValid ? root.telemetry.load + "%" : "—%" }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: 7; radius: 4; color: "#343b45"
                    Rectangle { height: parent.height; width: parent.width * (root.loadValid ? root.telemetry.load / 100 : 0); radius: 4; color: root.loadColor }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { color: root.normalColor; opacity: 0.65; text: "0 W"; font.pointSize: 9 }
                    Item { Layout.fillWidth: true }
                    Text { color: root.normalColor; opacity: 0.65; text: root.hidValue("rated", 1, 0, " W"); font.pointSize: 9 }
                }
                Repeater {
                    model: [["Input voltage", root.hidValue("input", 1, 0, " V")], ["Battery voltage", root.hidValue("battery", 100, 2, " V")], ["Estimated runtime", root.runtimeText()]]
                    delegate: RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Text { color: root.normalColor; opacity: 0.8; text: modelData[0]; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { color: root.normalColor; font.bold: true; text: modelData[1] }
                    }
                }
                Text { visible: !root.hidLive || !!root.telemetry.error; color: root.cautionColor; Layout.fillWidth: true; wrapMode: Text.Wrap; text: root.hidLive ? (root.telemetry.error || "") : "HID telemetry unavailable"; font.pointSize: 9 }
            }
            Text { color: root.normalColor; text: "Last read: " + root.lastRead + " · UPower"; opacity: 0.65; font.pointSize: 9; Layout.fillWidth: true; elide: Text.ElideRight }
        }
    }
}
