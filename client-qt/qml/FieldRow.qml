import QtQuick
import QtQuick.Layouts

Item {
    id: row
    property var cards: []
    property string label: ""
    property var selectedInstances: []
    property bool selectionActive: false
    property real maximumCardHeight: 170
    property bool reverseCards: false
    property var interaction: null
    property var movingInstances: []
    function pointFor(sequence, target) {
        const h = Math.min(maximumCardHeight, height, (width - 96) / Math.max(1, cards.length) * 254 / 177 - 14)
        const w = h * 177 / 254, count = Math.max(1, cards.length)
        const point = row.mapToItem(target, (width - count * w - (count - 1) * 10) / 2 + Math.min(sequence, count - 1) * (w + 10), (height - h) / 2)
        return {x: point.x, y: point.y, width: w, rotation: reverseCards ? 180 : 0}
    }
    signal cardActivated(int instance, var anchor)
    implicitHeight: 80
    RowLayout {
        anchors.fill: parent
        spacing: 6
        Text {
            Layout.preferredWidth: 36
            text: row.label
            color: "#768ba2"
            font.pixelSize: 10
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Row {
                anchors.centerIn: parent
                spacing: 10
                Repeater {
                    model: row.cards
                    delegate: CardTile {
                        id: handCard
                        required property var modelData
                        height: Math.min(row.maximumCardHeight, row.height, (row.width - 96) / Math.max(1, row.cards.length) * 254 / 177 - 14)
                        width: height * 177 / 254
                        rotation: row.reverseCards ? 180 : 0
                        compact: true
                        cardData: modelData
                        opacity: row.movingInstances.indexOf(modelData.instance) >= 0 ? 0 : 1
                        chosen: row.selectedInstances.indexOf(modelData.instance) >= 0 || (!!row.interaction && row.interaction.chosen(modelData.instance))
                        selectable: row.selectionActive || (!!row.interaction && row.interaction.selectable(modelData.instance))
                        transform: Translate { y: handCard.hovered ? -7 : 0; Behavior on y { NumberAnimation { duration: 90 } } }
                        z: hovered ? 2 : 1
                        onClicked: row.cardActivated(modelData.instance, this)
                    }
                }
            }
        }
        Item { Layout.preferredWidth: 36 }
    }
}
