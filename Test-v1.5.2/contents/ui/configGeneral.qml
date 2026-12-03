import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
ColumnLayout {
    id: page
    property alias cfg_percentageLow: low.value
    property alias cfg_percentageCritical: critical.value
    property alias cfg_percentageAction: action.value
    property alias cfg_showPowerPolicy: policy.checked
    property bool cfg_showOutputLoad: true
    property int cfg_telemetryMode: -1
    onCfg_telemetryModeChanged: load.currentIndex = cfg_telemetryMode < 0 ? (cfg_showOutputLoad ? 0 : 2) : cfg_telemetryMode
    onCfg_showOutputLoadChanged: if (cfg_telemetryMode < 0) load.currentIndex = cfg_showOutputLoad ? 0 : 2
    property alias cfg_refreshInterval: refresh.value
    QQC2.Label { text: "Visual battery thresholds"; font.bold: true }
    GridLayout {
        columns: 3
        QQC2.Label { text: "Low battery" }
        QQC2.SpinBox { id: low; from: 3; to: 100; editable: true }
        QQC2.Label { text: "%" }
        QQC2.Label { text: "Critical battery" }
        QQC2.SpinBox { id: critical; from: 2; to: 99; editable: true }
        QQC2.Label { text: "%" }
        QQC2.Label { text: "Action reference" }
        QQC2.SpinBox { id: action; from: 1; to: 98; editable: true }
        QQC2.Label { text: "%" }
    }
    QQC2.Label {
        Layout.fillWidth: true; wrapMode: Text.WordWrap
        text: "Visual settings only. Action is a reference value, not a shutdown trigger. Actual policy is managed by KDE and UPower."
    }
    QQC2.Label {
        visible: !(action.value < critical.value && critical.value < low.value)
        Layout.fillWidth: true; wrapMode: Text.WordWrap; color: "#e05252"
        text: "Action must be below Critical, and Critical below Low. Invalid settings use visual defaults (40/20/10)."
    }
    QQC2.Label { text: "Appearance"; font.bold: true }
    QQC2.CheckBox { id: policy; text: "Show power policy details" }
    QQC2.Label { text: "Extended telemetry" }
    QQC2.ComboBox { id: load; model: ["Automatic", "Always show", "Never show"]; onActivated: page.cfg_telemetryMode = currentIndex }
    QQC2.Label { text: "Monitoring"; font.bold: true }
    RowLayout {
        QQC2.Label { text: "Refresh interval" }
        QQC2.SpinBox { id: refresh; from: 1; to: 60; editable: true }
        QQC2.Label { text: "seconds" }
    }
    Item { Layout.fillHeight: true }
}
