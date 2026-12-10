import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

ColumnLayout {
    id: page
    property alias cfg_showPowerPolicy: policy.checked
    property bool cfg_showOutputLoad: true
    property int cfg_telemetryMode: -1
    property alias cfg_showUpsIdentity: upsIdentity.checked
    property alias cfg_upsBrandLabel: brandLabelField.text
    property alias cfg_showPowerSource: powerSource.checked
    property alias cfg_showBatteryStatus: batteryStatus.checked
    property alias cfg_showCommunication: communication.checked
    property alias cfg_showWarning: warning.checked
    property alias cfg_showRatedOutput: ratedOutput.checked
    property alias cfg_showInputVoltage: inputVoltage.checked
    property alias cfg_showBatteryVoltage: batteryVoltage.checked
    property alias cfg_showEstimatedRuntime: estimatedRuntime.checked
    property alias cfg_showWidgetTitle: widgetTitle.checked
    property alias cfg_showLastRead: lastRead.checked
    property alias cfg_showMonitoringSource: monitoringSource.checked

    QQC2.CheckBox { id: policy; text: "Show power policy details" }

    QQC2.Label { text: "Extended telemetry" }
    QQC2.ComboBox {
        model: ["Automatic", "Always show", "Never show"]
        currentIndex: page.cfg_telemetryMode < 0 ? (page.cfg_showOutputLoad ? 0 : 2) : page.cfg_telemetryMode
        onActivated: page.cfg_telemetryMode = currentIndex
    }

    RowLayout {
        Layout.fillWidth: true
        QQC2.Label { id: brandLabel; text: "UPS brand label" }
        QQC2.TextField {
            id: brandLabelField
            Layout.fillWidth: true
            placeholderText: "Use detected brand"
            Accessible.name: brandLabel.text
        }
    }

    QQC2.Label { text: "Show widget elements"; font.bold: true }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        VisibilityRow { id: upsIdentity; label: "UPS brand and model" }
        VisibilityRow { id: powerSource; label: "Power source"; alternate: true }
        VisibilityRow { id: batteryStatus; label: "Battery status" }
        VisibilityRow { id: communication; label: "Communication"; alternate: true }
        VisibilityRow { id: warning; label: "Warning" }
        VisibilityRow { id: ratedOutput; label: "Rated output"; alternate: true }
        VisibilityRow { id: inputVoltage; label: "Input voltage" }
        VisibilityRow { id: batteryVoltage; label: "Battery voltage"; alternate: true }
        VisibilityRow { id: estimatedRuntime; label: "Estimated runtime" }
        VisibilityRow { id: widgetTitle; label: "UPS Buddies"; alternate: true }
        VisibilityRow { id: lastRead; label: "Last read" }
        VisibilityRow { id: monitoringSource; label: "Monitoring source (UPower + USB HID or NUT)"; alternate: true }
    }
    Item { Layout.fillHeight: true }

    component VisibilityRow: Rectangle {
        id: row
        required property string label
        property bool alternate: false
        property alias checked: visibilityButton.checked

        Layout.fillWidth: true
        implicitWidth: rowLayout.implicitWidth + 16
        implicitHeight: rowLayout.implicitHeight + 4
        color: alternate ? rowLabel.palette.alternateBase : rowLabel.palette.base

        RowLayout {
            id: rowLayout
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.topMargin: 2
            anchors.bottomMargin: 2

            QQC2.Label {
                id: rowLabel
                Layout.fillWidth: true
                text: row.label
                wrapMode: Text.WordWrap
            }

            QQC2.ToolButton {
                id: visibilityButton
                checkable: true
                display: QQC2.AbstractButton.IconOnly
                text: checked ? qsTr("Hide %1").arg(row.label) : qsTr("Show %1").arg(row.label)
                icon.name: checked ? "view-visible" : "view-hidden"
                Accessible.name: text
                QQC2.ToolTip.visible: hovered || activeFocus
                QQC2.ToolTip.text: text
            }
        }
    }
}
