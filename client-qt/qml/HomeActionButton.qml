import QtQuick
import "Theme.js" as Theme

UiButton {
    id: control
    property color accent: Theme.own
    implicitHeight: 38
    background: Rectangle {
        radius: 6
        color: control.primary ? (control.down?Theme.primaryDown:control.accent)
            : control.down ? Theme.buttonDown
            : Qt.tint(control.hovered?Theme.buttonHover:Theme.button,Qt.rgba(control.accent.r,control.accent.g,control.accent.b,0.12))
        border.color: control.enabled ? control.accent : Theme.borderSoft
        opacity: control.enabled?1:0.5
        Rectangle {
            visible:!control.primary
            x:0;y:10;width:3;height:parent.height-20;radius:1.5;color:control.accent
        }
    }
}
