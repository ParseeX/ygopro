import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    property string title: ""
    property string subtitle: ""
    property var cards: []
    readonly property int columns: Math.max(2, Math.floor((width - 28) / 82))
    property var interaction: null
    property var movingInstances: []
    signal cardActivated(int instance, var anchor)
    color: "#121c29"
    radius: 8
    border.color: "#263747"
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            Label { text: panel.title; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#e5ecf4" }
            Item { Layout.fillWidth: true }
            Label { text: panel.cards.length; font.pixelSize: 13; color: "#93a8bf" }
        }
        Label { text: panel.subtitle; color: "#8497ac"; font.pixelSize: 11 }
        GridView {
            id: cardsView
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: width / panel.columns
            cellHeight: (cellWidth - 7) * 254 / 177 + 7
            model: panel.cards
            ScrollBar.vertical: ScrollBar {}
            delegate: CardTile {
                required property var modelData
                width: cardsView.cellWidth - 7
                height: width * 254 / 177
                compact: true
                chosen: !!panel.interaction && panel.interaction.chosen(modelData.instance)
                selectable: !!panel.interaction && panel.interaction.selectable(modelData.instance)
                cardData: modelData
                opacity: panel.movingInstances.indexOf(modelData.instance) >= 0 ? 0 : 1
                onClicked: panel.cardActivated(modelData.instance, this)
            }
        }
    }
}
