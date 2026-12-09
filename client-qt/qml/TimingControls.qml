import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Grid {
    id: controls
    property var session: client.session
    property bool compact: false
    property bool vertical: false
    property bool squareButtons: false
    property bool showSurrender: false
    property bool surrenderEnabled: false
    readonly property int buttonCount: showSurrender ? 4 : 3
    signal surrenderRequested()
    property real buttonHeight: 30
    property real textSize: compact ? 11 : 13
    columns: vertical ? 1 : buttonCount
    spacing: 5
    Repeater {
        model: (controls.showSurrender ? [{mode: 0, label: "投降", icon: "surrender", surrender: true}] : []).concat([
            {mode: 1, label: "忽略时点", icon: "ignore"},
            {mode: 2, label: "全部时点", icon: "all"},
            {mode: 3, label: "可用时点", icon: "available"}])
        delegate: UiButton {
            id: button
            required property var modelData
            objectName: modelData.surrender ? "surrenderButton" : "timingMode-" + modelData.mode
            text: controls.squareButtons ? "" : modelData.label
            Accessible.name: modelData.label
            dangerous: modelData.surrender === true
            implicitHeight: controls.buttonHeight
            width: controls.squareButtons ? controls.buttonHeight : controls.vertical ? controls.width : controls.compact ? (controls.width - controls.spacing * (controls.buttonCount-1)) / controls.buttonCount : implicitWidth
            topPadding: 0; bottomPadding: 0
            leftPadding: controls.compact ? 2 : 12
            rightPadding: leftPadding
            font.pixelSize: controls.textSize
            font.weight: controls.squareButtons ? Font.DemiBold : Font.Normal
            highlighted: !modelData.surrender && controls.session.chainMode === modelData.mode
            enabled: !modelData.surrender || controls.surrenderEnabled
            contentItem: Item {
                implicitWidth: caption.implicitWidth; implicitHeight: caption.implicitHeight
                Text {
                    id: caption
                    anchors.fill: parent; visible: !controls.squareButtons
                    text: button.text; font: button.font
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    color: !button.enabled ? Theme.disabledText : button.highlighted ? Theme.primaryInk : Theme.text
                }
                ControlIcon {
                    objectName: "controlIcon-" + button.modelData.mode
                    anchors.centerIn: parent; visible: controls.squareButtons
                    width: controls.buttonHeight * 0.62; height: width
                    kind: button.modelData.icon
                    ink: button.modelData.surrender ? "#ffffff" : button.highlighted ? Theme.primaryInk : Theme.text
                    opacity: button.enabled ? 1 : 0.45
                }
            }
            onClicked: {
                if(modelData.surrender) controls.surrenderRequested()
                else controls.session.chainMode = controls.session.chainMode === modelData.mode ? 0 : modelData.mode
            }
            ToolTip.visible: hovered; ToolTip.text: modelData.label
        }
    }
}
