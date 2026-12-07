import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    property string title: ""
    property string subtitle: ""
    property var cards: []
    readonly property int columns: width < 190 ? 2 : 3
    property var interaction: null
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
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            Flow {
                width: parent.width
                spacing: 7
                Repeater {
                    model: panel.cards
                    delegate: CardTile {
                        required property var modelData
                        width: (panel.width - 28 - 7 * (panel.columns - 1)) / panel.columns
                        height: width * 254 / 177
                        compact: true
                        chosen: !!panel.interaction && panel.interaction.chosen(modelData.instance)
                        selectable: !!panel.interaction && panel.interaction.selectable(modelData.instance)
                        cardData: modelData
                        onClicked: panel.cardActivated(modelData.instance, this)
                    }
                }
            }
        }
    }
}
