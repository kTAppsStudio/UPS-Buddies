import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.plasma.plasma5support as P5
ColumnLayout {
    id: page
    property string status: "Click Check to inspect extended telemetry."
    property string scriptPath: decodeURIComponent(Qt.resolvedUrl("../scripts/setup-usb-permissions.sh").toString().replace(/^file:\/\//, ""))
    function run(action) {
        let quoted = "'" + scriptPath.replace(/'/g, "'\\''") + "'"
        let command = action === "check" ? "timeout -k 1s 4s bash " + quoted + " check" : "konsole --hold -e bash " + quoted + " " + action
        runner.connectSource(command)
    }
    P5.DataSource {
        id: runner; engine: "executable"; connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName)
            page.status = data["exit code"] === 0 ? (data.stdout || "Finished. Click Check to verify.") : "Command failed. See README for manual setup."
        }
    }
    QQC2.Label { text: "Optional USB permissions"; font.bold: true }
    QQC2.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: "Basic UPower monitoring needs no extra permissions. Extended telemetry is discovered from standard USB HID descriptors. Setup opens Konsole and asks for confirmation before sudo. The rule grants the active desktop user access to matching USB devices." }
    QQC2.Button { text: "Check USB permissions"; onClicked: page.run("check") }
    QQC2.Button { text: "Install USB permissions"; onClicked: page.run("install") }
    QQC2.Button { text: "Remove USB permissions"; onClicked: page.run("remove") }
    QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: page.status }
    Item { Layout.fillHeight: true }
}
