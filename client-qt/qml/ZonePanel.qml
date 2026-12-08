import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    property string title: ""
    property var cards: []
    property real cardHeight: 100
    property int columns: 0
    property int visibleRows: 0
    property bool dimFaceDown: false
    readonly property real cardGap: columns > 0 ? 3 : 8
    readonly property real horizontalPadding: columns > 0 ? 7 : 12
    readonly property real verticalPadding: columns > 0 ? 5 : 12
    implicitHeight: visibleRows > 0 ? 32 + visibleRows * (cardHeight + cardGap) : 200
    property var interaction: null
    property var movingInstances: []
    readonly property bool locked: cards.some(c=>c.viewLocked)
    signal cardActivated(int instance, var anchor)
    color: "#121c29"
    radius: 8
    border.color: "#263747"
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: panel.horizontalPadding; anchors.rightMargin: panel.horizontalPadding
        anchors.topMargin: panel.verticalPadding; anchors.bottomMargin: panel.verticalPadding
        spacing: panel.columns > 0 ? 4 : 10
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 18
            Label { text: panel.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: "#e5ecf4" }
            Item { Layout.fillWidth: true }
            Label { text: panel.cards.length; font.pixelSize: 13; color: "#93a8bf" }
        }
        GridView {
            id: cardsView
            objectName: "zoneCardsView"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: panel.columns > 0 ? Math.floor(width / panel.columns) : panel.cardHeight * 177 / 254 + panel.cardGap
            cellHeight: panel.cardHeight + panel.cardGap
            model: panel.locked ? [] : panel.cards.slice().reverse()
            ScrollBar.vertical: ScrollBar {}
            delegate: CardTile {
                required property var modelData
                width: panel.cardHeight * 177 / 254
                height: panel.cardHeight
                compact: true
                chosen: !!panel.interaction && panel.interaction.chosen(modelData.instance)
                selectable: !!panel.interaction && panel.interaction.selectable(modelData.instance)
                activatable: !!panel.interaction && panel.interaction.activatable(modelData.instance)
                cardData: modelData
                dimFaceDown: panel.dimFaceDown
                opacity: panel.movingInstances.indexOf(modelData.instance) >= 0 ? 0 : 1
                onClicked: panel.cardActivated(modelData.instance, this)
            }
        }
        Label {visible: panel.locked;text: "当前不能查看墓地";color: "#a9b7c8";Layout.alignment: Qt.AlignHCenter}
    }
}
