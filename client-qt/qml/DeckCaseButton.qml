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
    readonly property color faceColor:({fusion:"#574364",ritual:"#36546e",synchro:"#929b99",xyz:"#262c35",link:"#285a7c",pendulum:"#805336",effect:"#805336",spell:"#316454",trap:"#75435f",normal:"#897044"})[boxKind] || "#897044"
    readonly property color ink:"#34464c"
    objectName:"practiceDeckChoice-"+deckIndex
    hoverEnabled:true
    padding:0
    background:Item {
        // 翻盖套盒的正投影：上盖包住盒身，双道包边延续参考卡盒的结构。
        Rectangle {
            x:1;y:2;width:parent.width-2;height:parent.height-3;radius:4
            color:control.hovered?Qt.lighter(control.faceColor,1.05):control.faceColor
            border.color:control.hovered || control.activeFocus?Theme.own:Qt.darker(control.faceColor,1.35)
            Behavior on color {ColorAnimation {duration:130}}
            Rectangle {visible:control.boxKind==="pendulum";x:1;y:parent.height*0.43;width:parent.width-2;height:parent.height*0.57-1;radius:3;color:"#316454"}
            Rectangle {x:5;y:7;width:parent.width-10;height:parent.height-13;radius:1;color:"transparent";border.color:Qt.lighter(control.faceColor,1.18)}
            Rectangle {x:8;y:9;width:parent.width-16;height:parent.height-18;color:"transparent";border.color:Qt.darker(control.faceColor,1.12)}
            Rectangle {x:1;y:parent.height*0.43-1;width:parent.width-2;height:4;color:Qt.darker(control.faceColor,1.6)}
            Rectangle {x:1;y:parent.height-4;width:parent.width-2;height:3;radius:1;color:Qt.darker(control.faceColor,1.4)}
            Rectangle {
                x:-1;y:-1;width:parent.width+2;height:parent.height*0.43;radius:4
                color:control.hovered?Qt.lighter(control.faceColor,1.1):Qt.lighter(control.faceColor,1.04)
                border.color:Qt.lighter(control.faceColor,1.18)
                Rectangle {x:5;y:3;width:parent.width-10;height:parent.height-4;radius:2;color:"transparent";border.color:Qt.lighter(control.faceColor,1.12)}
            }
        }
    }
    contentItem:Item {
        Rectangle {
            objectName:"deckNameSticker-"+control.deckIndex
            x:7;y:5;width:parent.width-14;height:parent.height*0.43-9
            color:"#c8ccbf";radius:1;rotation:-0.6
            border.color:"#a5ac9f";border.width:0.5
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
            radius:1;color:"#c8ccbf";rotation:-1
            Text {
                anchors.centerIn:parent
                objectName:"deckDateText-"+control.deckIndex
                text:control.modified.replace(" ","\n");textFormat:Text.PlainText;color:control.ink
                font.family:"Microsoft YaHei UI";font.pixelSize:control.compact?6:9
            }
        }
    }
    ToolTip {
        id:caseTip;objectName:"deckCaseTooltip-"+control.deckIndex
        parent:Overlay.overlay
        visible:control.hovered && control.enabled
        delay:450
        text:control.deckName+"\n"+control.modified
        width:Math.min(280,implicitWidth,parent?parent.width-16:280)
        contentItem:Text {text:caseTip.text;wrapMode:Text.Wrap;color:Theme.text;font.family:"Microsoft YaHei UI";font.pixelSize:13}
        background:Rectangle {color:Theme.panelRaised;radius:5;border.color:Theme.borderSoft}
        onAboutToShow:{
            if(!parent)return
            const points=[[0,0],[control.width,0],[control.width,control.height],[0,control.height]].map(p=>control.mapToItem(parent,p[0],p[1]))
            const left=Math.min(...points.map(p=>p.x)),right=Math.max(...points.map(p=>p.x)),top=Math.min(...points.map(p=>p.y)),bottom=Math.max(...points.map(p=>p.y))
            x=Math.max(8,Math.min(parent.width-width-8,(left+right-width)/2))
            y=top>=height+14?top-height-6:Math.max(8,Math.min(parent.height-height-8,bottom+6))
        }
    }
}
