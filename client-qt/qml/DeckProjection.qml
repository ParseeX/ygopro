import QtQuick
import "Theme.js" as Theme

Item {
    id: projection
    property var sections: []
    // 两套轻量卡图交替显示：加载期间保留完整旧投影，避免局部卡图逐张闪现。
    property int frontBuffer:0
    property bool loading:false
    readonly property var displayedSections:buffers.itemAt(frontBuffer)?buffers.itemAt(frontBuffer).cards:[]
    function prepare(){
        const next=buffers.itemAt(1-frontBuffer)
        if(!next)return
        loading=true;next.cards=sections
        Qt.callLater(publishIfReady)
    }
    function publishIfReady(){
        if(!loading)return
        const next=buffers.itemAt(1-frontBuffer)
        if(next && next.ready()){frontBuffer=1-frontBuffer;loading=false}
    }
    onSectionsChanged:Qt.callLater(prepare)
    Component.onCompleted:prepare()
    property real availableHeight: 240
    property real maximumHeight: availableHeight
    property real maximumWidth: 420
    property real beamLength: 60
    property real sourceX:width/2
    property var beamOccluder:null
    function refreshBeam(){beam.requestPaint()}
    signal editRequested()
    property real hoverLift:pointer.containsMouse?3:0
    Behavior on hoverLift {NumberAnimation {duration:160;easing.type:Easing.OutCubic}}
    MouseArea {id:pointer;objectName:"deckProjectionPointer";anchors.fill:parent;z:5;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:projection.editRequested()}
    readonly property int mainCount: displayedSections.length ? displayedSections[0].cards.length : 0
    readonly property int sectionCount: displayedSections.filter(section=>section.cards.length>0).length
    readonly property real rowUnits: Math.max(1,Math.ceil(mainCount/10))
        +(displayedSections.length>1 && displayedSections[1].cards.length ? Math.ceil(displayedSections[1].cards.length/15)*2/3:0)
        +(displayedSections.length>2 && displayedSections[2].cards.length ? Math.ceil(displayedSections[2].cards.length/15)*2/3:0)
    // 按固定容量预算单卡尺寸，实际张数只决定行数，40/60 卡不会各自缩放。
    function unitForSize(widthLimit,available,maximum){
        return Math.max(8,Math.min((widthLimit-8)/10,
            (available-14)/(16/3*254/177),(maximum-14)/(22/3*254/177)))
    }
    property real unit:unitForSize(maximumWidth,availableHeight,maximumHeight)
    width: unit*10+8
    height:sectionCount?unit*rowUnits*254/177+3*Math.max(0,sectionCount-1)+8:48
    Item {
    anchors.fill:parent
    transform:Translate {y:-projection.hoverLift}
    Rectangle {
        anchors.fill:parent;radius:8;color:pointer.containsMouse?"#e0344650":"#d42b3943";border.color:pointer.containsMouse?Theme.own:"#789bc3b9"
        Behavior on color {ColorAnimation {duration:160}}
        Behavior on border.color {ColorAnimation {duration:160}}
        Rectangle {x:12;y:0;width:parent.width-24;height:1;color:Theme.own;opacity:0.55}
    }
    Text {anchors.centerIn:parent;visible:projection.sectionCount===0;text:"点击编辑卡组";color:Theme.secondary;font.pixelSize:13}
    Repeater {
        id:buffers;model:2
        delegate:Column {
            id:table
            required property int index
            property var cards:[]
            readonly property bool front:index===projection.frontBuffer
            x:4;y:4;width:projection.width-8;spacing:3;opacity:front?1:0
            function ready(){
                if(groups.count!==cards.length)return false
                for(let g=0;g<groups.count;++g){
                    const group=groups.itemAt(g)
                    if(!group || group.tiles.count!==cards[g].cards.length)return false
                    for(let i=0;i<group.tiles.count;++i){
                        const tile=group.tiles.itemAt(i)
                        if(!tile || !tile.artworkSettled)return false
                    }
                }
                return true
            }
            Repeater {
                id:groups;model:table.cards
                delegate:Grid {
                    id:section
                    required property var modelData
                    required property int index
                    property alias tiles:tiles
                    visible:modelData.cards.length>0;columns:index===0?10:15;spacing:0
                    readonly property real tileWidth:table.width/columns
                    Repeater {
                        id:tiles;model:section.modelData.cards
                        onItemAdded:Qt.callLater(projection.publishIfReady)
                        delegate:Rectangle {
                            id:tile
                            required property var modelData
                            required property int index
                            readonly property var cardData:modelData
                            readonly property bool hovered:false
                            readonly property bool artworkReady:art.status===Image.Ready
                            readonly property bool artworkSettled:art.status!==Image.Loading
                            objectName:(table.front?"projectedDeckCard-":"loadingDeckCard-")+section.index+"-"+index
                            width:section.tileWidth;height:width*254/177;color:"#283240"
                            Image {
                                id:art;anchors.fill:parent;anchors.margins:0.5
                                source:tile.cardData.image || ""
                                asynchronous:true;cache:true;mipmap:true;sourceSize:Qt.size(177,254)
                                fillMode:Image.PreserveAspectFit
                                onStatusChanged:Qt.callLater(projection.publishIfReady)
                            }
                            Text {anchors.fill:parent;anchors.margins:2;visible:art.status===Image.Error || art.status===Image.Null;text:tile.cardData.name || "";color:Theme.secondary;font.pixelSize:8;wrapMode:Text.WrapAnywhere;elide:Text.ElideRight}
                        }
                    }
                }
            }
        }
    }
    // 光束收束到盒身背面的固定镜头；不覆盖卡图或拦截鼠标。
    Canvas {
        id:beam
        y:parent.height;width:parent.width;height:projection.beamLength+projection.hoverLift
        onWidthChanged:requestPaint()
        onHeightChanged:requestPaint()
        Connections {
            target:projection
            function onSourceXChanged(){beam.requestPaint()}
            function onXChanged(){beam.requestPaint()}
            function onYChanged(){beam.requestPaint()}
            function onBeamOccluderChanged(){beam.requestPaint()}
        }
        onPaint:{
            const c=getContext("2d");c.reset()
            const g=c.createLinearGradient(0,0,0,height)
            g.addColorStop(0,"#08a8e2cf");g.addColorStop(0.6,"#18a8e2cf");g.addColorStop(1,"#42c6ffeb")
            c.fillStyle=g;c.beginPath();c.moveTo(4,0);c.lineTo(width-4,0)
            c.lineTo(projection.sourceX+2,height);c.lineTo(projection.sourceX-2,height);c.closePath();c.fill()
            // 灯体藏在盒背，只以柔和的出光点交代光束来源。
            c.fillStyle="#55c6ffeb";c.beginPath();c.ellipse(projection.sourceX-3,height-2,6,2);c.fill()
            c.strokeStyle="#24a8e2cf";c.lineWidth=1
            c.beginPath();c.moveTo(4,0);c.lineTo(projection.sourceX-2,height);c.moveTo(width-4,0);c.lineTo(projection.sourceX+2,height);c.stroke()
            // 盒盖是不透明实体，折边与厚度一起遮挡光束。
            const lid=projection.beamOccluder
            if(lid) {
                const points=lid.projectedOutline?lid.projectedOutline(beam):[[0,0],[lid.width,0],[lid.width,lid.height],[0,lid.height]].map(p=>lid.mapToItem(beam,p[0],p[1]))
                c.globalCompositeOperation="destination-out";c.fillStyle="#ffffff"
                c.beginPath();c.moveTo(points[0].x,points[0].y)
                for(let i=1;i<points.length;++i)c.lineTo(points[i].x,points[i].y)
                c.closePath();c.fill();c.globalCompositeOperation="source-over"
            }
        }
    }
    }
}
