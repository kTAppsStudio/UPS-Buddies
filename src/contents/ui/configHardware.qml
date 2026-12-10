import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5
import "usbPermissions.js" as UsbPermissions
import "nut.js" as Nut

ColumnLayout {
    id: page
    property alias cfg_monitoringProvider: provider.currentIndex
    property alias cfg_nutHost: nut.host
    property alias cfg_nutPort: nut.port
    property alias cfg_nutDevice: nut.device
    property string status: "Check USB permissions to see which readings are available."
    property bool busy: false
    readonly property url setupScript: Qt.resolvedUrl("../scripts/setup-usb-permissions.sh")

    readonly property bool usbSelected: cfg_monitoringProvider !== 1
    readonly property string upowerProbe: "LC_ALL=C timeout -k 1s 4s upower -e"
    readonly property string localNutProbe: Nut.command("localhost", 3493)
    property bool localNutRunning: false
    property bool checkingLocalNut: false
    property int probeGeneration: 0
    property int pendingProbeGeneration: 0

    Component.onCompleted: Qt.callLater(checkLocalNut)
    onUsbSelectedChanged: Qt.callLater(checkLocalNut)
    onVisibleChanged: Qt.callLater(checkLocalNut)

    function checkLocalNut() {
        probeGeneration += 1
        localNutRunning = false
        startLocalNutCheck()
    }

    function startLocalNutCheck() {
        if (!visible || !usbSelected || checkingLocalNut) return
        checkingLocalNut = true
        pendingProbeGeneration = probeGeneration
        localNutRunner.connectSource(upowerProbe)
    }

    P5.DataSource {
        id: localNutRunner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            if (page.pendingProbeGeneration !== page.probeGeneration || !page.visible || !page.usbSelected) {
                page.checkingLocalNut = false
                page.startLocalNutCheck()
                return
            }
            const success = data["exit code"] === 0
            if (sourceName === page.upowerProbe && success
                    && !/^\/org\/freedesktop\/UPower\/devices\/ups_\S+/m.test(data.stdout || "")) {
                connectSource(page.localNutProbe)
                return
            }
            page.checkingLocalNut = false
            page.localNutRunning = sourceName === page.localNutProbe && success
        }
    }

    function run(action) {
        if (action === "check") checkLocalNut()
        page.busy = true
        const guided = action === "add" || action === "remove"
        page.status = guided
            ? "Review the rule in Konsole and confirm only if you want to proceed."
            : "Checking USB permissions…"
        runner.connectSource(UsbPermissions.launchCommand(setupScript, action))
    }

    P5.DataSource {
        id: runner
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            page.busy = false
            const code = data["exit code"]
            if (code === 124 || code === 137) {
                page.status = "The USB check timed out. Check the connection and try again."
            } else if (sourceName.startsWith("konsole ")) {
                page.status = code === 0
                    ? "See Konsole for the result. After reconnecting, select Check USB permissions."
                    : "Could not complete the Konsole action. See the terminal output or use the manual instructions."
            } else {
                page.status = (code === 0 ? data.stdout : data.stderr)
                    || "USB check failed. See the permission setup guide."
            }
        }
    }

    QQC2.Label { text: "Monitoring provider"; font.bold: true }
    QQC2.ComboBox {
        id: provider
        model: ["UPower / USB", "Network UPS Tools (NUT)"]
    }
    NutSettings {
        id: nut
        visible: provider.currentIndex === 1
        Layout.fillWidth: true
    }
    ColumnLayout {
        visible: page.usbSelected
        Layout.fillWidth: true
        QQC2.Label {
            visible: page.localNutRunning
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.bold: true
            text: "A local NUT server is running and UPower detects no UPS."
        }
        QQC2.Label {
            visible: page.localNutRunning
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "If NUT is monitoring this USB UPS, select NUT as the provider or stop the local NUT driver and reconnect the UPS USB data cable."
        }
        QQC2.Label { text: "Optional USB permissions"; font.bold: true }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Basic UPower monitoring needs no extra USB permissions. Add and Remove open Konsole for review and administrator authentication."
        }
        QQC2.Button { text: "Check USB permissions"; enabled: !page.busy; onClicked: page.run("check") }
        QQC2.Button { text: "Preview USB permission rule"; enabled: !page.busy; onClicked: page.run("rule") }
        QQC2.Button { text: "Add USB permissions…"; enabled: !page.busy; onClicked: page.run("add") }
        QQC2.Button { text: "Remove USB permissions…"; enabled: !page.busy; onClicked: page.run("remove") }
        QQC2.Button {
            id: manualHelp
            text: "Manual Bash instructions"
            checkable: true
        }
        QQC2.TextArea {
            visible: manualHelp.checked
            Layout.fillWidth: true
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            text: "Add: Review the proposed rule in Konsole and confirm. You can also run the same guided command from Bash:\n"
                + UsbPermissions.bashCommand(page.setupScript, "add") + "\n\n"
                + "Remove: Confirm only if the displayed rule belongs to UPS Buddies. The same guided removal command is:\n"
                + UsbPermissions.bashCommand(page.setupScript, "remove") + "\n\n"
                + "The commands refuse to overwrite a different rule or remove an unfamiliar rule. For legacy rules, inspect /etc/udev/rules.d/70-ups-buddies.rules and follow the separate manual steps in the Quick Install guide. Reconnect only the UPS USB data cable after changing rules."
        }
        QQC2.Button {
            visible: manualHelp.checked
            text: "Open USB permission guide"
            onClicked: Qt.openUrlExternally("https://github.com/kTAppsStudio/UPS-Buddies/blob/HEAD/UPS-Buddies-Quick-Install.md#optional-usb-permissions")
        }
        QQC2.TextArea {
            Layout.fillWidth: true
            text: page.status.trim()
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
        }
    }
    Item { Layout.fillHeight: true }
}
