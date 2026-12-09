import QtQuick
import "CardGeometry.js" as Geometry

Item {
    id: pile
    property int count: 0
    property var topCard: ({empty: true})
    property bool back: false
    property bool opponent: false
    property bool horizontal: false
    readonly property real cardRotation: (opponent ? 180 : 0) - (horizontal ? 90 : 0)
    property bool moving: false
    property bool activatable: false
    readonly property color edgeColor: "#354254"
    property real fieldCenterX: 500
    property real fieldCenterY: 360
    property real tiltDegrees: 30
    property real cameraDistance: 90 * Math.sqrt(8*8 + 7.8*7.8)
    readonly property real stackDepth: Geometry.stackDepth(count, height)
    readonly property var topLift: Geometry.stackLift(stackDepth, fieldCenterX, fieldCenterY, tiltDegrees, cameraDistance)
    readonly property int layerCount: Math.min(60, Math.max(0, count - 1))
    signal activated(int instance, var anchor)
    Canvas {
        id: stackSides
        objectName: "cardStackSides"
        readonly property real margin: pile.stackDepth*2+4
        x: -margin;y: -margin;width: pile.width+margin*2;height: pile.height+margin*2
        visible: pile.count>1
        antialiasing: true
        Connections {
            target: pile
            function onCountChanged() {stackSides.requestPaint()}
            function onWidthChanged() {stackSides.requestPaint()}
            function onHeightChanged() {stackSides.requestPaint()}
            function onCardRotationChanged() {stackSides.requestPaint()}
            function onFieldCenterXChanged() {stackSides.requestPaint()}
            function onFieldCenterYChanged() {stackSides.requestPaint()}
            function onTiltDegreesChanged() {stackSides.requestPaint()}
            function onCameraDistanceChanged() {stackSides.requestPaint()}
        }
        onPaint: {
            const ctx=getContext("2d");ctx.reset();ctx.clearRect(0,0,width,height);ctx.translate(margin,margin)
            const base=Geometry.rectangle(0,0,pile.width,pile.height,pile.cardRotation).corners
            function layer(fraction) {
                const lift=Geometry.stackLift(pile.stackDepth*fraction,pile.fieldCenterX,pile.fieldCenterY,pile.tiltDegrees,pile.cameraDistance)
                return base.map(p=>({x:pile.width/2+(p.x-pile.width/2)*lift.scale+lift.x,y:pile.height/2+(p.y-pile.height/2)*lift.scale+lift.y}))
            }
            const top=layer(1)
            // 先画连续侧面，再加细卡层；避免每张完整矩形叠成锯齿阶梯。
            for(let i=0;i<4;++i) {
                const j=(i+1)%4,a=base[i],b=base[j],ta=top[i],tb=top[j]
                if((b.y-a.y)*(ta.x+tb.x-a.x-b.x)-(b.x-a.x)*(ta.y+tb.y-a.y-b.y)>=0)continue
                ctx.beginPath();ctx.moveTo(a.x,a.y);ctx.lineTo(b.x,b.y);ctx.lineTo(tb.x,tb.y);ctx.lineTo(ta.x,ta.y);ctx.closePath()
                ctx.fillStyle=Math.abs(b.x-a.x)>Math.abs(b.y-a.y)?Qt.lighter(pile.edgeColor,1.18):Qt.darker(pile.edgeColor,1.12);ctx.fill()
                ctx.strokeStyle=Qt.darker(pile.edgeColor,1.4);ctx.lineWidth=0.35
                for(let n=1;n<pile.count;++n) {
                    const edge=layer(n/pile.count)
                    ctx.beginPath();ctx.moveTo(edge[i].x,edge[i].y);ctx.lineTo(edge[j].x,edge[j].y);ctx.stroke()
                }
            }
        }
    }
    CardTile {
        edgeColor: pile.edgeColor
        width: pile.width; height: pile.height
        x: pile.topLift.x; y: pile.topLift.y; scale: pile.topLift.scale
        visible: pile.count > 0 && !pile.moving
        cardData: pile.back ? ({code: 0, kind: "hidden", known: false, empty: false}) : pile.topCard
        rotation: pile.cardRotation
        compact: true
        activatable: pile.activatable
        onClicked: pile.activated(cardData.instance || 0, this)
    }
}
