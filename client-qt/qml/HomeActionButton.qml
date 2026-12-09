import QtQuick
import "Theme.js" as Theme

UiButton {
    id: control
    property color accent: Theme.own
    property int symbol: 0
    implicitHeight: 44
    font.family: "Microsoft YaHei UI"
    font.pixelSize: 13
    font.weight: Font.Medium
    background: Rectangle {
        radius: 8
        color: control.down ? "#34414b" : control.hovered ? "#52626c" : "#3e4c57"
        border.color: control.activeFocus || control.hovered ? control.accent : "#70818c"
        opacity: control.enabled ? 1 : 0.5
        Behavior on color { ColorAnimation { duration:120 } }
        Rectangle {
            x:12;y:1;width:parent.width-24;height:1
            color:control.accent;opacity:control.hovered?0.75:0.25
        }
    }
    contentItem: Item {
        implicitWidth: label.implicitWidth+28
        Row {
            anchors.centerIn:parent;spacing:8
            opacity:control.enabled?1:0.5
            Canvas {
                width:18;height:20;anchors.verticalCenter:parent.verticalCenter
                onPaint: {
                    const c=getContext("2d");c.reset();c.strokeStyle=control.accent;c.lineWidth=1.35;c.lineCap="round";c.lineJoin="round"
                    if(control.symbol<2) {
                        c.strokeRect(2,6,9,12);c.strokeRect(6,2,9,12)
                        if(control.symbol===0){c.beginPath();c.moveTo(9,5);c.lineTo(12,5);c.lineTo(12,8);c.moveTo(12,5);c.lineTo(8,10);c.stroke()}
                        else {c.beginPath();c.moveTo(8,8);c.lineTo(10,10);c.lineTo(13,6);c.stroke()}
                    } else if(control.symbol===2) {
                        c.strokeRect(1,2,6,6);c.strokeRect(11,12,6,6)
                        c.beginPath();c.moveTo(7,5);c.lineTo(14,5);c.lineTo(14,10);c.moveTo(4,10);c.lineTo(4,15);c.lineTo(9,15);c.stroke()
                    } else {
                        c.beginPath();c.moveTo(5,2);c.lineTo(13,2);c.lineTo(13,8);c.quadraticCurveTo(13,12,9,12);c.quadraticCurveTo(5,12,5,8);c.closePath()
                        c.moveTo(5,4);c.lineTo(2,4);c.lineTo(2,7);c.lineTo(5,9);c.moveTo(13,4);c.lineTo(16,4);c.lineTo(16,7);c.lineTo(13,9)
                        c.moveTo(9,12);c.lineTo(9,17);c.moveTo(5,18);c.lineTo(13,18);c.stroke()
                    }
                }
            }
            Text {id:label;text:control.text;font:control.font;color:Theme.text;anchors.verticalCenter:parent.verticalCenter}
        }
    }
}
