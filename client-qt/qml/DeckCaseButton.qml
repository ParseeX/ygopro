import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

AbstractButton {
    id:control
    property bool compact:false
    property string deckName:""
    property string modified:""
    property int deckIndex:0
    property string boxKind:"normal"
    readonly property color faceColor:({fusion:"#76618c",ritual:"#557898",synchro:"#d4d8d7",xyz:"#343943",link:"#397aa1",pendulum:"#b48055",effect:"#b48055",spell:"#438a7a",trap:"#a45c86",normal:"#bd9e65"})[boxKind] || "#bd9e65"
    readonly property color ink:"#34464c"
    objectName:"practiceDeckChoice-"+deckIndex
    hoverEnabled:true
    padding:0
    background:Item {
        // 翻盖套盒的正投影：上盖包住盒身，双道包边延续参考卡盒的结构。
        Rectangle {
            x:1;y:2;width:parent.width-2;height:parent.height-3;radius:4
            color:control.hovered?Qt.lighter(control.faceColor,1.12):control.faceColor
            border.color:control.hovered || control.activeFocus?Theme.own:Qt.lighter(control.faceColor,1.38)
            Behavior on color {ColorAnimation {duration:130}}
            Rectangle {visible:control.boxKind==="pendulum";x:1;y:parent.height*0.43;width:parent.width-2;height:parent.height*0.57-1;radius:3;color:"#438a7a"}
            Rectangle {x:5;y:7;width:parent.width-10;height:parent.height-13;radius:1;color:"transparent";border.color:Qt.lighter(control.faceColor,1.5);opacity:0.65}
            Rectangle {x:8;y:9;width:parent.width-16;height:parent.height-18;color:"transparent";border.color:Qt.lighter(control.faceColor,1.5);opacity:0.4}
            Rectangle {x:1;y:parent.height*0.43;width:parent.width-2;height:3;color:"#40303c43"}
            Rectangle {
                x:-1;y:-1;width:parent.width+2;height:parent.height*0.43;radius:4
                color:control.hovered?Qt.lighter(control.faceColor,1.23):Qt.lighter(control.faceColor,1.12)
                border.color:Qt.lighter(control.faceColor,1.42)
                Rectangle {x:5;y:3;width:parent.width-10;height:parent.height-4;radius:2;color:"transparent";border.color:Qt.lighter(control.faceColor,1.6);opacity:0.7}
            }
        }
    }
    contentItem:Item {
        Rectangle {
            objectName:"deckNameSticker-"+control.deckIndex
            x:7;y:5;width:parent.width-14;height:parent.height*0.43-9
            color:"#d8dfd6";radius:1;rotation:-0.6
            border.color:"#eef0e8";border.width:0.5
            Text {
                objectName:"practiceDeckTitle-"+control.deckIndex
                anchors.fill:parent;anchors.margins:3
                text:control.deckName;textFormat:Text.PlainText;color:control.ink
                font.family:"Microsoft YaHei UI";font.pixelSize:control.compact?9:13;font.weight:Font.Medium
                horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
                wrapMode:Text.WrapAnywhere;maximumLineCount:3;elide:Text.ElideRight
            }
        }
        Rectangle {
            x:9;y:parent.height*0.72;width:parent.width-18;height:control.compact?20:30
            radius:1;color:"#d8dfd6";rotation:-1
            Text {
                anchors.centerIn:parent
                objectName:"deckDateText-"+control.deckIndex
                text:control.modified.replace(" ","\n");textFormat:Text.PlainText;color:control.ink
                font.family:"Microsoft YaHei UI";font.pixelSize:control.compact?6:9
            }
        }
    }
    ToolTip.visible:hovered
    ToolTip.text:deckName+"\n"+modified
}
