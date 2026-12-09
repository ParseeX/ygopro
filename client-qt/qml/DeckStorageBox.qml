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
    property bool interactionReady:false
    property var files:[]
    signal previewRequested(var file)
    signal previewCancelled(var file)
    signal deckChosen(var file)
    property real fieldX: 307
    property real fieldY: 405
    property real tiltDegrees: 20
    property real cameraDistance: 90 * Math.sqrt(8*8 + 7.8*7.8)
    readonly property real bodyHeight: 112
    readonly property real lidThickness: 12
    property real lift: hovered || lidMouse.containsMouse || activeFocus || opened ? 6 : 0
    readonly property real lidHeight: bodyHeight + lidThickness + lift
    readonly property var projectionSource:pointAt(width/2,-5,bodyHeight-6)
    property real opening: opened ? 1 : 0
    Behavior on opening { NumberAnimation { duration:520;easing.type:Easing.InOutCubic } }
    readonly property real lidAngle:Math.max(0,(opening-0.18)/0.82)*Math.PI*115/180
    readonly property bool innerLid:lidAngle>Math.PI/2
    readonly property var lidTopCorners:lidAt(lidHeight,3)
    readonly property var lidCorners:lidAt(innerLid?bodyHeight+lift:lidHeight,3)
    property alias lidSurface:lid
    function lidAt(z,inset) {
        const n=inset || 0,a=lidAngle,base=bodyHeight+lift,thickness=z-base
        return [[-n,-n],[width+n,-n],[width+n,height+n],[-n,height+n]].map(p=>
            pointAt(p[0],-n+(p[1]+n)*Math.cos(a)-thickness*Math.sin(a),base+(p[1]+n)*Math.sin(a)+thickness*Math.cos(a)))
    }
    function flapAt(thickness){
        // 前侧磁吸折边先掀起，再随整片盒盖绕后铰链翻开。
        const a=lidAngle,fold=(90-35*Math.min(1,opening/0.18))*Math.PI/180,b=a-fold
        const y=-3+(height+6)*Math.cos(a),z=bodyHeight+lift+(height+6)*Math.sin(a)
        return [[-3,0],[width+3,0],[width+3,26],[-3,26]].map(p=>
            pointAt(p[0],y+p[1]*Math.cos(b)-thickness*Math.sin(b),z+p[1]*Math.sin(b)+thickness*Math.cos(b)))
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
            function sides(bottom,top,fill,stroke,skipFront) {
                for(let i=0;i<4;++i) {
                    if(skipFront && i===2)continue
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
            sides(base,rim,"#282c31","#52585f",true)
            // 前沿留取盒凹口，两端包住内盒；凹口也是实体壁面的一部分。
            const frontWall=[box.pointAt(0,box.height,0),box.pointAt(box.width,box.height,0),
                box.pointAt(box.width,box.height,box.bodyHeight),box.pointAt(box.width-18,box.height,box.bodyHeight),
                box.pointAt(box.width-24,box.height,box.bodyHeight-28),box.pointAt(24,box.height,box.bodyHeight-28),
                box.pointAt(18,box.height,box.bodyHeight),box.pointAt(0,box.height,box.bodyHeight)]
            face(frontWall,"#2c3035","#596068")
            // 盒身前沿的包边与拉片同样具有真实高度，不能贴到盒盖平面。
            sides(box.cornersAt(5),box.cornersAt(11),"#202429")
            // 六单位的实体包边与八单位的内壁落差，盒内卡盒贴着内壁摆放。
            const innerTop=box.cornersAt(box.bodyHeight,-6),innerFloor=box.cornersAt(box.bodyHeight-8,-6)
            face(innerFloor,"#202428","#30363c")
            for(let i=0;i<4;++i) {
                const j=(i+1)%4
                if(i===2)continue
                face([rim[i],rim[j],innerTop[j],innerTop[i]],i===0?"#4a5056":"#383e44","#777f87")
                face([innerTop[i],innerTop[j],innerFloor[j],innerFloor[i]],"#2a3036","#41484f")
            }
            // 凹口上沿与背部柔性铰链。
            face([box.pointAt(24,box.height,box.bodyHeight-28),box.pointAt(box.width-24,box.height,box.bodyHeight-28),
                box.pointAt(box.width-24,box.height-6,box.bodyHeight-28),box.pointAt(24,box.height-6,box.bodyHeight-28)],"#4b525a","#777f87")
            for(const x of [box.width*0.22,box.width*0.78])face([box.pointAt(x-9,-4,box.bodyHeight),box.pointAt(x+9,-4,box.bodyHeight),
                box.pointAt(x+9,5,box.bodyHeight),box.pointAt(x-9,5,box.bodyHeight)],"#20252a","#4a5159")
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
            sides(bottom,box.lidTopCorners,"#191d22","#677078")
            const flap=box.flapAt(6)
            sides(box.flapAt(0),flap,"#1f2429","#59636d")
            face(flap,"#30363c","#777f87")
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
                enabled:box.selectionEnabled && box.interactionReady && box.opening>=0.999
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
                        onHoveredChanged:{if(hovered)box.previewRequested(modelData.file);else if(!activeFocus)box.previewCancelled(modelData.file)}
                        onActiveFocusChanged:if(activeFocus)box.previewRequested(modelData.file)
                        onClicked:box.deckChosen(modelData.file)
                    }
                }
            }
        }
        Item {
            id:lid
            z:3
            objectName:"deckBoxLid"
            width:box.width;height:box.height
            transform:Matrix4x4 {matrix:Geometry.matrix(box.lidCorners,lid.width,lid.height)}
            Rectangle {
                anchors.fill:parent;radius:3
                gradient:Gradient {
                    GradientStop {position:0;color:box.innerLid?"#41464c":"#34393f"}
                    GradientStop {position:1;color:box.innerLid?"#30363c":"#252a30"}
                }
                border.color:"#777f87"
                Rectangle {anchors.fill:parent;anchors.margins:4;radius:2;color:"transparent";border.color:"#1c2127"}
                Canvas {
                    anchors.fill:parent
                    onPaint:{
                        const c=getContext("2d");c.reset();c.fillStyle="#0bd0d5db"
                        for(let y=8;y<height-8;y+=4)for(let x=8;x<width-8;x+=5){const n=(x*13+y*7)%11;if(n<4)c.fillRect(x,y,1,n===0?2:1)}
                        c.fillStyle="#53737c85"
                        for(let x=8;x<width-8;x+=5){c.fillRect(x,6,2,0.6);c.fillRect(x,height-7,2,0.6)}
                        for(let y=10;y<height-10;y+=5){c.fillRect(6,y,0.6,2);c.fillRect(width-7,y,0.6,2)}
                    }
                }
                Rectangle {visible:!box.innerLid;x:24;y:7;width:3;height:parent.height-14;color:"#929da8"}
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
