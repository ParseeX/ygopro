import QtQuick
import QtQuick.Controls

Grid {
    id: controls
    property var session: client.session
    property bool compact: false
    property bool vertical: false
    property bool squareButtons: false
    property real buttonHeight: 30
    property real textSize: compact ? 11 : 13
    columns: vertical ? 1 : 3
    spacing: 5
    Repeater {
        model: [{mode: 1, label: "忽略时点", shortLabel: "略"}, {mode: 2, label: "全部时点", shortLabel: "全"}, {mode: 3, label: "可用时点", shortLabel: "可"}]
        delegate: UiButton {
            required property var modelData
            objectName: "timingMode-" + modelData.mode
            text: controls.squareButtons ? modelData.shortLabel : modelData.label
            Accessible.name: modelData.label
            implicitHeight: controls.buttonHeight
            width: controls.squareButtons ? controls.buttonHeight : controls.vertical ? controls.width : controls.compact ? (controls.width - controls.spacing * 2) / 3 : implicitWidth
            topPadding: 0; bottomPadding: 0
            leftPadding: controls.compact ? 2 : 12
            rightPadding: leftPadding
            font.pixelSize: controls.textSize
            font.weight: controls.squareButtons ? Font.DemiBold : Font.Normal
            highlighted: controls.session.chainMode === modelData.mode
            onClicked: controls.session.chainMode = controls.session.chainMode === modelData.mode ? 0 : modelData.mode
            ToolTip.visible: hovered; ToolTip.text: modelData.label
        }
    }
}
