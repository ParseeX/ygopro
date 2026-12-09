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
    // 保留卡面类型色；用低反差的漫反射明暗表现哑光，不靠压暗底色制造厚度。
    readonly property color faceColor:({fusion:"#aa82c5",ritual:"#6b9fca",synchro:"#dcded8",xyz:"#303138",link:"#397eb6",pendulum:"#c28b58",effect:"#c28b58",spell:"#399c8b",trap:"#b76c97",normal:"#d8bd73"})[boxKind] || "#d8bd73"
    property color surfaceColor:hovered?Qt.lighter(faceColor,1.025):faceColor
    Behavior on surfaceColor {ColorAnimation {duration:130}}
    readonly property color ink:"#34464c"
    objectName:"practiceDeckChoice-"+deckIndex
    hoverEnabled:true
    padding:0
    background:Item {
        // 上盖包住盒身；各类卡盒共用柔和面光与单道压边。
        Rectangle {
            x:1;y:2;width:parent.width-2;height:parent.height-3;radius:4
            gradient:Gradient {
                GradientStop {position:0;color:control.surfaceColor}
                GradientStop {position:1;color:Qt.darker(control.surfaceColor,1.055)}
            }
            border.color:control.hovered || control.activeFocus?Theme.own:Qt.darker(control.faceColor,1.24)
            Rectangle {
                visible:control.boxKind==="pendulum";x:1;y:parent.height*0.43;width:parent.width-2;height:parent.height*0.57-1;radius:3
                gradient:Gradient {GradientStop {position:0;color:"#399c8b"} GradientStop {position:1;color:"#369384"}}
            }
            Rectangle {x:5;y:7;width:parent.width-10;height:parent.height-13;radius:2;color:"transparent";border.color:Qt.darker(control.faceColor,1.09)}
            Rectangle {x:1;y:parent.height*0.43-1;width:parent.width-2;height:3;color:Qt.darker(control.faceColor,1.22)}
            Rectangle {x:1;y:parent.height-3;width:parent.width-2;height:2;radius:1;color:Qt.darker(control.faceColor,1.2)}
            Rectangle {
                x:-1;y:-1;width:parent.width+2;height:parent.height*0.43;radius:4
                gradient:Gradient {
                    GradientStop {position:0;color:Qt.lighter(control.surfaceColor,1.015)}
                    GradientStop {position:1;color:Qt.darker(control.surfaceColor,1.025)}
                }
                border.color:Qt.darker(control.faceColor,1.12)
            }
        }
    }
    contentItem:Item {
        Rectangle {
            objectName:"deckNameSticker-"+control.deckIndex
            x:7;y:5;width:parent.width-14;height:parent.height*0.43-9
            color:"#e3e1d3";radius:1;rotation:-0.6
            border.color:"#babdb2";border.width:0.5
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
            radius:1;color:"#e3e1d3";rotation:-1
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
