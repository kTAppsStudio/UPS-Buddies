import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5
import "nut.js" as Nut

ColumnLayout {
    id: page
    property alias host: hostField.text
    property alias port: portField.value
    property alias device: deviceField.text
    property string operation: ""
    property string requestTarget: ""
    readonly property string server: Nut.server(host, port)
    readonly property string target: Nut.command(host, port, device)
    property int clientState: -1
    property string status: ""
    property var devices: []

    onVisibleChanged: Qt.callLater(checkWhenVisible)
    Component.onCompleted: Qt.callLater(checkWhenVisible)

    function checkWhenVisible() {
        if (visible) run("check", Nut.checkClient)
    }
    onServerChanged: {
        devices = []
        status = ""
    }
    onDeviceChanged: status = ""

    function run(action, command) {
        if (operation || !command) return
        operation = action
        requestTarget = action === "test" ? target : server
        runner.connectSource(command)
    }

    P5.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            const action = page.operation
            page.operation = ""
            const code = data["exit code"]
            if (action === "install") {
                page.run("check", Nut.checkClient)
                return
            }
            if (action === "check") {
                page.clientState = code
                return
            }
            if (page.requestTarget !== (action === "test" ? page.target : page.server))
                return
            if (code !== 0) {
                if (code === 127) page.run("check", Nut.checkClient)
                page.status = Nut.error(code) + ". " + String(data.stderr || "").trim().slice(0, 400)
                return
            }
            if (action === "discover") {
                page.devices = [...new Set(String(data.stdout || "").split(/\s+/).filter(Nut.validUps))]
                if (page.devices.length === 1 && !page.device)
                    page.device = page.devices[0]
                page.status = page.devices.length ? "Select a discovered UPS or enter its name." : "No UPS devices found."
            } else {
                page.status = Nut.read(data.stdout || "", page.device) ? "Connected. UPS telemetry received."
                                                                     : "Connected, but no UPS telemetry was received."
            }
        }
    }

    QQC2.Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "Connect to an existing NUT server. Use localhost for a server on this computer, or a server on a trusted LAN or VPN."
    }
    GridLayout {
        columns: 2
        Layout.fillWidth: true
        QQC2.Label { text: "Server" }
        QQC2.TextField { id: hostField; Layout.fillWidth: true; placeholderText: "localhost"; maximumLength: 255 }
        QQC2.Label { text: "Port" }
        QQC2.SpinBox { id: portField; from: 1; to: 65535; value: 3493; editable: true }
        QQC2.Label { text: "UPS name" }
        QQC2.TextField { id: deviceField; Layout.fillWidth: true; maximumLength: 128 }
    }
    QQC2.ComboBox {
        Layout.fillWidth: true
        visible: page.devices.length > 0
        model: page.devices
        currentIndex: page.devices.indexOf(page.device)
        displayText: currentIndex < 0 ? "Discovered UPS devices" : currentText
        onActivated: index => { page.device = page.devices[index] }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        QQC2.Button {
            text: "Discover UPS devices"
            enabled: page.clientState === 0 && !page.operation && !!page.server
            onClicked: page.run("discover", Nut.command(page.host, page.port))
        }
        QQC2.Button {
            text: "Test connection"
            enabled: page.clientState === 0 && !page.operation && !!page.target
            onClicked: page.run("test", page.target)
        }
    }
    QQC2.Label {
        visible: page.status !== "" || page.operation !== ""
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: page.operation === "install" ? "Review the installation in Konsole and close it when finished."
            : page.operation ? "Working…" : page.status
    }

    QQC2.Label {
        visible: page.clientState > 0
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.bold: true
        text: "NUT client required. Install the package that provides upsc using your distribution’s package manager."
    }
    QQC2.Button {
        visible: page.clientState === 10
        enabled: !page.operation
        text: "Install NUT client…"
        onClicked: page.run("install", Nut.installClient)
    }
    QQC2.TextField {
        visible: page.clientState > 0
        Layout.fillWidth: true
        readOnly: true
        selectByMouse: true
        text: "sudo apt install nut-client"
        Accessible.name: "Manual install command for Debian and Ubuntu"
    }
    QQC2.Label {
        visible: page.clientState > 0
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        text: "The command above is for Debian and Ubuntu, including Kubuntu."
    }
    QQC2.Button {
        visible: page.clientState !== 0
        enabled: !page.operation
        text: "Check for NUT client"
        onClicked: page.run("check", Nut.checkClient)
    }
}
