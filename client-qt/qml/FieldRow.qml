import QtQuick
import "CardGeometry.js" as Geometry

Item {
    id: row
    property var cards: []
    property var selectedInstances: []
    property bool selectionActive: false
    property real maximumCardHeight: 170
    property bool reverseCards: false
    property var interaction: null
    property var movingInstances: []
    function heightFor(count) { return Math.min(maximumCardHeight,height,(width-Math.max(0,count-1)*8)/Math.max(1,count)*254/177) }
    function pointFor(sequence,target,count) {
        count = count || cards.length || 1
        const h=heightFor(count), w=h*177/254
        const x=(width-count*w-(count-1)*8)/2+Math.min(sequence,count-1)*(w+8), y=(height-h)/2
        const pose=Geometry.rectangle(x,y,w,h,reverseCards?180:0)
        return Geometry.pose(pose.corners.map(p => row.mapToItem(target,p.x,p.y)),pose.rotation)
    }
    signal cardActivated(int instance,var anchor)
    implicitHeight: 100
    Row {
        anchors.centerIn: parent; spacing: 8
        Repeater {
            model: row.cards
            delegate: CardTile {
                id: handCard
                required property var modelData
                height: row.heightFor(row.cards.length); width: height*177/254
                rotation: row.reverseCards ? 180 : 0
                compact: true; cardData: modelData
                opacity: row.movingInstances.indexOf(modelData.instance)>=0 ? 0 : 1
                chosen: row.selectedInstances.indexOf(modelData.instance)>=0 || (!!row.interaction && row.interaction.chosen(modelData.instance))
                selectable: row.selectionActive || (!!row.interaction && row.interaction.selectable(modelData.instance))
                transform: Translate { y: handCard.hovered ? -7 : 0; Behavior on y { NumberAnimation { duration: 90 } } }
                z: hovered ? 2 : 1
                onClicked: row.cardActivated(modelData.instance,this)
            }
        }
    }
}
