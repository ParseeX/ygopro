import QtQuick
import QtQuick.Controls

Row {
    id: controls
    property var session: client.session
    property bool compact: false
    spacing: 5
    Repeater {
        model: [{mode: 1, label: "忽略时点"}, {mode: 2, label: "显示时点"}, {mode: 3, label: "可用时点"}]
        delegate: UiButton {
            required property var modelData
            objectName: "timingMode-" + modelData.mode
            text: modelData.label
            implicitHeight: 30
            width: controls.compact ? (controls.width - controls.spacing * 2) / 3 : implicitWidth
            leftPadding: controls.compact ? 2 : 12
            rightPadding: leftPadding
            font.pixelSize: controls.compact ? 11 : 13
            highlighted: controls.session.chainMode === modelData.mode
            onClicked: controls.session.chainMode = controls.session.chainMode === modelData.mode ? 0 : modelData.mode
            ToolTip.visible: hovered; ToolTip.text: "再点一次恢复默认判断"
        }
    }
}
