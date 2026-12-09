import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme
import "CardGeometry.js" as Geometry

// 所有面均由同一个三维盒体生成，沿场地相机射线投回桌面，再统一投影。
AbstractButton {
    id: box
    property string deckName: ""
    property bool opened: false
    property bool selectionEnabled:false
    property var files:[]
    signal previewRequested(var file)
    signal deckChosen(var file)
    property real fieldX: 307
    property real fieldY: 405
    property real tiltDegrees: 20
    property real cameraDistance: 90 * Math.sqrt(8*8 + 7.8*7.8)
    readonly property real bodyHeight: 112
    readonly property real lidThickness: 5
    property real lift: hovered || lidMouse.containsMouse || activeFocus || opened ? 6 : 0
    readonly property real lidHeight: bodyHeight + lidThickness + lift
    readonly property var projectionSource:pointAt(width/2,-5,bodyHeight-6)
    property real opening: opened ? 1 : 0
    Behavior on opening { NumberAnimation { duration:380;easing.type:Easing.InOutCubic } }
    readonly property var lidCorners: lidAt(lidHeight, 3)
    property alias lidSurface:lid
    function lidAt(z,inset) {
        const n=inset || 0,a=opening*Math.PI*100/180
        return [[-n,-n],[width+n,-n],[width+n,height+n],[-n,height+n]].map(p=>
            pointAt(p[0],-n+(p[1]+n)*Math.cos(a),z+(p[1]+n)*Math.sin(a)))
    }
    implicitWidth: 386; implicitHeight: 120
    readonly property int slotCount:5
    padding:0;hoverEnabled:true
    opacity:enabled?1:0.6
    Accessible.name:"当前卡组："+deckName+"，更换卡组"
    Behavior on lift { NumberAnimation { duration:150 } }
    function pointAt(px,py,z) {
        const raised=Geometry.stackLift(z,fieldX+px,fieldY+py,tiltDegrees,cameraDistance)
        return {x:px+raised.x,y:py+raised.y}
    }
    function cornersAt(z,inset) {
        const n=inset || 0
        return [[-n,-n],[width+n,-n],[width+n,height+n],[-n,height+n]].map(p=>pointAt(p[0],p[1],z))
    }
    onLidCornersChanged:shell.requestPaint()
    background: Canvas {
        id:shell
        readonly property real margin:300
        x:-margin;y:-margin;width:box.width+margin*2;height:box.height+margin*2
        antialiasing:true
        onPaint: {
            const c=getContext("2d")
            c.reset();c.clearRect(0,0,width,height);c.translate(margin,margin)
            function face(points,fill,stroke) {
                c.beginPath();c.moveTo(points[0].x,points[0].y)
                for(let i=1;i<points.length;++i)c.lineTo(points[i].x,points[i].y)
                c.closePath();c.fillStyle=fill;c.fill()
                if(stroke){c.strokeStyle=stroke;c.lineWidth=1;c.stroke()}
            }
            function sides(bottom,top,fill,stroke) {
                for(let i=0;i<4;++i) {
                    const j=(i+1)%4,a=bottom[i],b=bottom[j],ta=top[i],tb=top[j]
                    // 背面剔除与卡堆相同，不能强行画出相机看不见的端面。
                    if((b.y-a.y)*(ta.x+tb.x-a.x-b.x)-(b.x-a.x)*(ta.y+tb.y-a.y-b.y)>=0)continue
                    face([a,b,tb,ta],fill,stroke)
                }
            }
            // 接触阴影位于 z=0 的桌面，盒子底部不悬空。
            for(let i=8;i>=0;--i) {
                c.globalAlpha=0.025+(8-i)*0.004
                face([{x:-i,y:-i+3},{x:box.width+i,y:-i+3},{x:box.width+i,y:box.height+i+3},{x:-i,y:box.height+i+3}],"#101e26")
            }
            c.globalAlpha=1
            const base=box.cornersAt(0),rim=box.cornersAt(box.bodyHeight)
            sides(base,rim,"#31424c","#647982")
            // 盒身前沿的包边与拉片同样具有真实高度，不能贴到盒盖平面。
            sides(box.cornersAt(5),box.cornersAt(11),"#25363f")
            const tabX=box.width/2,front=box.height+0.5
            face([box.pointAt(tabX-15,front,box.bodyHeight),box.pointAt(tabX+15,front,box.bodyHeight),
                  box.pointAt(tabX+15,front,box.bodyHeight-42),box.pointAt(tabX-15,front,box.bodyHeight-42)],"#24363f","#6b858c")
            // 六单位的实体包边与八单位的内壁落差，盒内卡盒贴着内壁摆放。
            const innerTop=box.cornersAt(box.bodyHeight,-6),innerFloor=box.cornersAt(box.bodyHeight-8,-6)
            face(rim,"#526873","#8ca0a6")
            face(innerFloor,"#263740","#273a42")
            for(let i=0;i<4;++i) {
                const j=(i+1)%4
                face([rim[i],rim[j],innerTop[j],innerTop[i]],i===0?"#72878f":"#526873","#8a9da4")
                face([innerTop[i],innerTop[j],innerFloor[j],innerFloor[i]],i===0?"#23343d":"#344b56","#4a626d")
            }
            // 打开后露出的分隔槽与卡组脊背也放在实际盒身内。
            if(box.opening>0.01 && !box.selectionEnabled) {
                c.globalAlpha=box.opening
                for(let i=0;i<box.slotCount;++i) {
                    const x=18+i*(box.width-36)/box.slotCount,w=(box.width-48)/box.slotCount
                    const top=[box.pointAt(x,12,box.bodyHeight-9),box.pointAt(x+w,12,box.bodyHeight-9),
                        box.pointAt(x+w,box.height-12,box.bodyHeight-9),box.pointAt(x,box.height-12,box.bodyHeight-9)]
                    face(top,i%2?"#647781":"#526970","#8a9ca2")
                    for(let j=0;j<3;++j){c.beginPath();const a=box.pointAt(x+5+j*3,18,box.bodyHeight-8),b=box.pointAt(x+5+j*3,box.height-18,box.bodyHeight-8);c.moveTo(a.x,a.y);c.lineTo(b.x,b.y);c.strokeStyle="#89999e";c.lineWidth=1;c.stroke()}
                }
                c.globalAlpha=1
            }
            const bottom=box.lidAt(box.bodyHeight+box.lift,3)
            sides(bottom,box.lidCorners,"#455d67","#80959c")
        }
    }
    contentItem: Item {
        Item {
            width:box.width;height:box.height;z:2
            visible:box.selectionEnabled
            opacity:box.opening
            transform:Matrix4x4 {matrix:Geometry.matrix(box.cornersAt(box.bodyHeight-8),width,height)}
            GridView {
                id:deckGrid;objectName:"practiceDeckGrid"
                x:6;y:6;width:parent.width-12;height:parent.height-12
                clip:true;model:box.files;cellWidth:width/5;cellHeight:height
                boundsBehavior:Flickable.StopAtBounds;flickableDirection:Flickable.VerticalFlick
                ScrollBar.vertical:ScrollBar {policy:ScrollBar.AsNeeded;width:3}
                WheelHandler {
                    target:null
                    onWheel:event=>{
                        const delta=event.pixelDelta.y || event.angleDelta.y/120*deckGrid.cellHeight
                        deckGrid.contentY=Math.max(deckGrid.originY,Math.min(deckGrid.originY+Math.max(0,deckGrid.contentHeight-deckGrid.height),deckGrid.contentY-delta))
                        event.accepted=true
                    }
                }
                delegate:Item {
                    required property var modelData
                    required property int index
                    width:deckGrid.cellWidth;height:deckGrid.cellHeight
                    DeckCaseButton {
                        x:0;y:0;width:parent.width;height:parent.height
                        compact:true;deckIndex:index;deckName:modelData.name;modified:modelData.modified
                        boxKind:modelData.boxKind || "normal"
                        onHoveredChanged:if(hovered)box.previewRequested(modelData.file)
                        onActiveFocusChanged:if(activeFocus)box.previewRequested(modelData.file)
                        onClicked:box.deckChosen(modelData.file)
                    }
                }
            }
        }
        Item {
            id:lid
            objectName:"deckBoxLid"
            width:box.width;height:box.height
            transform:Matrix4x4 {matrix:Geometry.matrix(box.lidCorners,lid.width,lid.height)}
            Rectangle {
                anchors.fill:parent;radius:3
                gradient:Gradient {
                    GradientStop {position:0;color:"#5e747d"}
                    GradientStop {position:1;color:"#4d646f"}
                }
                border.color:"#8c9fa5"
                Rectangle {anchors.fill:parent;anchors.margins:4;radius:2;color:"transparent";border.color:"#467f969f"}
                Rectangle {x:24;y:1;width:7;height:parent.height-2;color:Theme.own;opacity:0.8}
                Item {
                    anchors.fill:parent;opacity:Math.max(0,1-box.opening*4)
                    Text {
                        x:48;y:23;text:"当前卡组";color:"#d0dcdf"
                        font.family:"Microsoft YaHei UI";font.pixelSize:14;font.weight:Font.Normal
                    }
                    Text {
                        objectName:"practiceDeckName"
                        x:47;y:47;width:parent.width-100
                        text:box.deckName;elide:Text.ElideRight
                        color:"#f3f5f3";font.family:"Microsoft YaHei UI";font.pixelSize:22;font.weight:Font.Medium
                    }
                    Text {
                        anchors.right:parent.right;anchors.rightMargin:28;y:83
                        text:"更换卡组  ›";color:"#c1e8dd";font.family:"Microsoft YaHei UI";font.pixelSize:12
                    }
                }
            }
            // 盒盖超出底面时仍按真实投影后的表面响应点击。
            MouseArea {
                id:lidMouse;anchors.fill:parent;hoverEnabled:true;enabled:!box.selectionEnabled
                cursorShape:Qt.PointingHandCursor
                onClicked:box.clicked()
            }
        }
    }
}
