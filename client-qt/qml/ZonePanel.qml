import "Theme.js" as Theme
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel
    FontLoader {id:zoneDigits;source:"art/Oxanium.ttf"}
    property string title: ""
    property var cards: []
    property real cardHeight: 100
    property int columns: 0
    property int visibleRows: 0
    property bool dimFaceDown: false
    readonly property real cardGap: columns > 0 ? 2 : 8
    readonly property real horizontalPadding: columns > 0 ? 7 : 12
    readonly property real verticalPadding: columns > 0 ? 5 : 12
    implicitHeight: visibleRows > 0 ? 46 + visibleRows * (cardHeight + cardGap) : 200
    property var interaction: null
    property var movingInstances: []
    readonly property bool locked: cards.some(c=>c.viewLocked)
    signal cardActivated(int instance, var anchor)
    color: Theme.panel
    radius: 10
    border.color: Theme.border; border.width: 1
    readonly property color zoneAccent: title.indexOf("对方")===0 ? Theme.opponent : title.indexOf("额外")>=0 ? Theme.gold : Theme.own
    Rectangle { x: 1; y: 1; width: parent.width-2; height: 40; radius: 9; color: Theme.header }
    Rectangle { x: 1; y: 31; width: parent.width-2; height: 10; color: Theme.header }
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: panel.horizontalPadding; anchors.rightMargin: panel.horizontalPadding
        anchors.topMargin: panel.verticalPadding; anchors.bottomMargin: panel.verticalPadding
        spacing: panel.columns > 0 ? 4 : 10
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 32
            Rectangle { Layout.preferredWidth: 25; Layout.preferredHeight: 25; radius: 6; color: Theme.button
                Text { anchors.centerIn: parent; text: panel.title.indexOf("额外")>=0?"◇":panel.title.indexOf("除外")>=0?"↗":"≋"; color: panel.zoneAccent; font.pixelSize: 20 }
            }
            Label { Layout.fillWidth: true; text: panel.title; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.text; elide: Text.ElideRight }
            Item { Layout.fillWidth: true }
            Rectangle { Layout.preferredWidth: 34; Layout.preferredHeight: 23; radius: 5; color: Theme.panel
                Text { anchors.centerIn: parent; text: panel.cards.length; color: panel.zoneAccent; font.pixelSize: 14; font.family: zoneDigits.name; font.weight: Font.Medium }
            }
        }
        GridView {
            id: cardsView
            objectName: "zoneCardsView"
            Layout.fillWidth: panel.columns <= 0
            Layout.preferredWidth: panel.columns > 0 ? Math.ceil(panel.columns * cellWidth) : -1
            Layout.maximumWidth: panel.width - 2 * panel.horizontalPadding
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            clip: true
            // 按卡图加固定间距排列；侧栏的余量留在两边，不摊入每个格子。
            cellWidth: panel.cardHeight * 177 / 254 + panel.cardGap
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
        Label {visible: panel.locked;text: "当前不能查看墓地";color: Theme.muted;Layout.alignment: Qt.AlignHCenter}
    }
}
