import QtQuick
import QtQuick.Layouts

Item {
    id: row
    property var cards: []
    property string label: ""
    property var selectedInstances: []
    property bool selectionActive: false
    property bool alignExtraZones: false
    signal cardActivated(int instance)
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
                spacing: Math.max(8, parent.width * (row.alignExtraZones ? 2 : 1) / 5 - Math.min(61, parent.height * 0.72))
                Repeater {
                    model: row.cards
                    delegate: CardTile {
                        required property var modelData
                        width: Math.max(20, Math.min(61, row.height * 0.72))
                        height: Math.max(28, row.height)
                        compact: true
                        cardData: modelData
                        chosen: row.selectedInstances.indexOf(modelData.instance) >= 0
                        selectable: row.selectionActive
                        onClicked: row.cardActivated(modelData.instance)
                    }
                }
            }
        }
        Item { Layout.preferredWidth: 36 }
    }
}
