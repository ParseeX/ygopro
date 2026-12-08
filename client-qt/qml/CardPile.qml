import QtQuick
import "CardGeometry.js" as Geometry

Item {
    id: pile
    property int count: 0
    property var topCard: ({empty: true})
    property bool back: false
    property bool opponent: false
    property bool moving: false
    readonly property real stackDepth: Geometry.stackDepth(count)
    readonly property int layerCount: Math.min(8, Math.max(0, count - 1))
    signal activated(int instance, var anchor)
    Repeater {
        model: pile.layerCount
        Rectangle {
            required property int index
            width: pile.width; height: pile.height
            x: pile.stackDepth * 0.18 * index / pile.layerCount
            y: -pile.stackDepth * index / pile.layerCount
            color: index % 2 ? "#d8d1bd" : "#827d70"; border.color: "#292b2e"; border.width: 0.7
        }
    }
    CardTile {
        width: pile.width; height: pile.height
        x: pile.stackDepth * 0.18; y: -pile.stackDepth
        visible: pile.count > 0 && !pile.moving
        cardData: pile.back ? ({code: 0, kind: "hidden", known: false, empty: false}) : pile.topCard
        rotation: pile.opponent ? 180 : 0
        compact: true
        onClicked: pile.activated(cardData.instance || 0, this)
    }
}
