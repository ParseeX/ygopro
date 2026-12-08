import QtQuick
import "CardGeometry.js" as Geometry

Item {
    id: pile
    property int count: 0
    property var topCard: ({empty: true})
    property bool back: false
    property bool opponent: false
    property bool moving: false
    property bool activatable: false
    readonly property color edgeColor: "#354254"
    property real fieldCenterX: 500
    property real fieldCenterY: 360
    readonly property real stackDepth: Geometry.stackDepth(count)
    readonly property var topLift: Geometry.stackLift(stackDepth, fieldCenterX, fieldCenterY)
    readonly property int layerCount: Math.min(60, Math.max(0, count - 1))
    signal activated(int instance, var anchor)
    Repeater {
        model: pile.layerCount
        Rectangle {
            required property int index
            readonly property var lift: Geometry.stackLift(pile.stackDepth * index / pile.layerCount, pile.fieldCenterX, pile.fieldCenterY)
            width: pile.width; height: pile.height
            x: lift.x; y: lift.y; scale: lift.scale
            color: index % 2 ? pile.edgeColor : Qt.darker(pile.edgeColor, 1.15)
            border.color: Qt.darker(pile.edgeColor, 1.5); border.width: 0.35
        }
    }
    CardTile {
        edgeColor: pile.edgeColor
        width: pile.width; height: pile.height
        x: pile.topLift.x; y: pile.topLift.y; scale: pile.topLift.scale
        visible: pile.count > 0 && !pile.moving
        cardData: pile.back ? ({code: 0, kind: "hidden", known: false, empty: false}) : pile.topCard
        rotation: pile.opponent ? 180 : 0
        compact: true
        activatable: pile.activatable
        onClicked: pile.activated(cardData.instance || 0, this)
    }
}
