import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

Button {
    id: control
    property bool primary: false
    readonly property bool emphasized: primary || highlighted || checked
    implicitHeight: 32
    leftPadding: 12
    rightPadding: 12
    hoverEnabled: true
    background: Rectangle {
        radius: 6
        color: !control.enabled ? Theme.buttonDisabled
            : control.emphasized ? (control.down ? Theme.primaryDown : Theme.own)
            : control.down ? Theme.buttonDown : control.hovered ? Theme.buttonHover : Theme.button
        border.width: 1
        border.color: control.activeFocus ? Theme.own : control.emphasized ? "transparent" : Theme.borderSoft
    }
    contentItem: Text {
        text: control.text
        font: control.font
        color: !control.enabled ? Theme.disabledText : control.emphasized ? Theme.primaryInk : Theme.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
