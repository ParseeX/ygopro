import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    property string title: ""
    property string subtitle: ""
    property var cards: []
    signal cardActivated(int instance)
    color: "#18212e"
    radius: 10
    border.color: "#2a3748"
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
                        width: Math.max(36, (panel.width - 44) / 3)
                        height: width * 1.4
                        compact: true
                        cardData: modelData
                        onClicked: panel.cardActivated(modelData.instance)
                    }
                }
            }
        }
    }
}
