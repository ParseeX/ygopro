import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

// 直接绘制卡盒，随界面缩放保持清晰；整只盒子都是更换卡组的入口。
AbstractButton {
    id: box
    property string deckName: ""
    property bool opened: false
    property real lift: hovered || activeFocus || opened ? 7 : 0
    implicitWidth: 440
    implicitHeight: 122
    hoverEnabled: true
    Accessible.name: "当前卡组：" + deckName + "，更换卡组"
    Behavior on lift { NumberAnimation { duration: 150 } }
    onLiftChanged: shell.requestPaint()
    opacity: enabled ? 1 : 0.6

    background: Item {
        Rectangle {
            x: 20; y: 105; width: parent.width - 32; height: 13
            radius: 6; color: "#30212b33"
        }
        Canvas {
            id: shell
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), w = width
                c.clearRect(0, 0, width, height)
                function face(points, fill, stroke) {
                    c.beginPath();c.moveTo(points[0][0],points[0][1])
                    for(let i=1;i<points.length;++i)c.lineTo(points[i][0],points[i][1])
                    c.closePath();c.fillStyle=fill;c.fill()
                    if(stroke){c.strokeStyle=stroke;c.lineWidth=1;c.stroke()}
                }
                // 斜顶、薄盖沿与深色端面形成长条收纳盒的实体轮廓。
                face([[14,38],[w-28,38],[w-8,18],[34,18]], "#26343d", "#81939d")
                for(let i=0;i<8;++i) {
                    const x=42+i*(w-90)/8
                    face([[x,35],[x+18,21],[x+36,21],[x+18,35]], i===3?"#93beaf":"#6a7a85", "#34434d")
                }
                const g=c.createLinearGradient(0,43,0,108)
                g.addColorStop(0,"#465762");g.addColorStop(1,"#2d3b46")
                face([[14,38],[w-28,38],[w-28,108],[14,108]],g,"#71818b")
                face([[w-28,38],[w-8,18],[w-8,88],[w-28,108]],"#25343e","#60737f")
                const l=box.lift
                face([[10,34-l],[w-29,34-l],[w-5,10-l],[34,10-l]],"#5f737e","#8e9ea5")
                face([[10,34-l],[w-29,34-l],[w-29,42-l],[10,42-l]],"#485d68","#7b8e97")
                face([[w-29,34-l],[w-5,10-l],[w-5,18-l],[w-29,42-l]],"#3b515e","#718690")
                // 盒盖上只留一根低调的薄荷色识别带。
                face([[40,33-l],[46,33-l],[70,11-l],[64,11-l]],Theme.own)
            }
        }
    }
    contentItem: Item {
        Text {
            x: 31; y: 53; text: "当前卡组"; color: Theme.muted
            font.pixelSize: 11; font.letterSpacing: 1
        }
        Text {
            objectName: "practiceDeckName"
            x: 30; y: 74; width: parent.width - 157
            text: box.deckName; elide: Text.ElideRight
            color: Theme.text; font.pixelSize: 18; font.weight: Font.DemiBold
        }
        Rectangle {
            x: parent.width-117; y: 57; width: 76; height: 35; radius: 3
            color: box.hovered || box.opened ? Theme.own : "#39534f"
            border.color: "#73998e"
            Text {
                anchors.centerIn: parent; text: "更换卡组  ›"
                color: box.hovered || box.opened ? Theme.primaryInk : Theme.own
                font.pixelSize: 11
            }
        }
    }
}
