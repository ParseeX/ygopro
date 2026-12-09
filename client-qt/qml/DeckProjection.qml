import QtQuick
import "Theme.js" as Theme

Item {
    id: projection
    property var sections: []
    property real availableHeight: 240
    property real maximumWidth: 420
    property real beamLength: 60
    property real sourceX:width/2
    property var beamOccluder:null
    function refreshBeam(){beam.requestPaint()}
    signal editRequested()
    property real hoverLift:pointer.containsMouse?3:0
    Behavior on hoverLift {NumberAnimation {duration:160;easing.type:Easing.OutCubic}}
    MouseArea {id:pointer;objectName:"deckProjectionPointer";anchors.fill:parent;z:5;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:projection.editRequested()}
    readonly property int mainCount: sections.length ? sections[0].cards.length : 0
    readonly property int sectionCount: sections.filter(section=>section.cards.length>0).length
    readonly property real rowUnits: Math.max(1,Math.ceil(mainCount/10))
        +(sections.length && sections[1].cards.length ? Math.ceil(sections[1].cards.length/15)*2/3:0)
        +(sections.length && sections[2].cards.length ? Math.ceil(sections[2].cards.length/15)*2/3:0)
    readonly property real unit: Math.max(8,Math.min((maximumWidth-8)/10,(availableHeight-8-3*Math.max(0,sectionCount-1))/(rowUnits*254/177)))
    width: unit*10+8
    height:sectionCount?table.height+8:48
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
    Column {
        id:table;x:4;y:4;width:parent.width-8;spacing:3
        Repeater {
            model:projection.sections
            delegate:Grid {
                id:section
                required property var modelData
                required property int index
                visible:modelData.cards.length>0
                columns:index===0?10:15
                spacing:0
                readonly property real tileWidth:(table.width-spacing*(columns-1))/columns
                Repeater {
                    model:section.modelData.cards
                    delegate:CardTile {
                        required property var modelData
                        required property int index
                        objectName:"projectedDeckCard-"+section.index+"-"+index
                        width:section.tileWidth;height:width*254/177
                        cardData:modelData;showName:false;compact:true;enabled:false;hoverEnabled:false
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
            // 盒盖是不透明实体：用实际投影后的四角遮挡光束，而非固定遮罩。
            const lid=projection.beamOccluder
            if(lid) {
                const points=[[0,0],[lid.width,0],[lid.width,lid.height],[0,lid.height]].map(p=>lid.mapToItem(beam,p[0],p[1]))
                c.globalCompositeOperation="destination-out";c.fillStyle="#ffffff"
                c.beginPath();c.moveTo(points[0].x,points[0].y)
                for(let i=1;i<4;++i)c.lineTo(points[i].x,points[i].y)
                c.closePath();c.fill();c.globalCompositeOperation="source-over"
            }
        }
    }
    }
}
