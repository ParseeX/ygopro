import QtQuick
import "Theme.js" as Theme

Rectangle {
    id: badge
    property string text: ""
    property color ink: Theme.number
    property real textSize: 18
    property real horizontalPadding: 7
    property real verticalPadding: 3
    property bool animateChanges:false
    onTextChanged:if(animateChanges)digitShift.restart()
    property alias textObjectName: caption.objectName
    readonly property string numberFamily: digits.name
    default property alias content: inner.data
    implicitWidth: Math.max(caption.implicitWidth, inner.childrenRect.width) + horizontalPadding * 2
    implicitHeight: Math.max(caption.implicitHeight, inner.childrenRect.height) + verticalPadding * 2
    width: implicitWidth
    height: implicitHeight
    radius: 5
    color: Theme.badge
    border.color: Theme.badgeBorder
    border.width: 0.8
    data: [
        FontLoader { id: digits; source: "art/Oxanium.ttf" },
        Text {
            id: caption
            anchors.centerIn: parent
            text: badge.text
            visible: text.length > 0
            color: badge.ink
            font.family: digits.name
            font.pixelSize: badge.textSize
            font.weight: Font.Medium
            transform:Translate {id:digitOffset}
        },
        NumberAnimation {id:digitShift;target:digitOffset;property:"y";from:2;to:0;duration:100;easing.type:Easing.OutCubic},
        Item { id: inner; width: childrenRect.width; height: childrenRect.height; anchors.centerIn: parent }
    ]
}
