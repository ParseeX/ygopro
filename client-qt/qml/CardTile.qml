import QtQuick
import QtQuick.Controls

AbstractButton {
    id: tile
    objectName: "card-" + (cardData.instance || 0)
    property var cardData: ({})
    property bool compact: false
    property bool showName: true
    property bool chosen: false
    property bool selectable: false
    property bool activatable: false
    property bool effectActive: cardData.effectActive === true && client.session.active
    property color edgeColor: "#354254"
    readonly property real markerScale: Math.min(width/80, height/(80*254/177))
    readonly property color operableColor: "#b8e5c778"
    readonly property bool artworkReady: artwork.status === Image.Ready
    readonly property bool emptySlot: cardData.empty === true
    readonly property bool concealed: cardData.kind === "hidden"
    readonly property bool setOnField: cardData.faceDown === true
        && (cardData.location === undefined || cardData.location === 4 || cardData.location === 8)
    readonly property color cardColor: {
        switch (cardData.kind) {
        case "spell": return "#4da99b"
        case "trap": return "#be87b7"
        case "fusion": return "#a78ed0"
        case "synchro": return "#c8d2d6"
        case "xyz": return "#8992a0"
        case "link": return "#729bd8"
        default: return "#c6a376"
        }
    }
    implicitWidth: 70
    implicitHeight: implicitWidth * 254 / 177
    padding: 0
    enabled: !emptySlot
    hoverEnabled: true
    onHoveredChanged: if(hovered && cardData.instance && !emptySlot) client.hoverCard(cardData.instance)
    focusPolicy: Qt.NoFocus
    Accessible.name: cardData.name || "空卡位"
    Accessible.description: concealed ? "身份未公开" : (setOnField ? "盖放，身份已知" : "")
    ToolTip.visible: hovered && !emptySlot && ToolTip.text.trim().length > 0
    ToolTip.delay: 450
    ToolTip.text: (cardData.name || "") + (setOnField && !concealed ? " · 盖放" : "")
        + (!concealed && cardData.stats ? "\n" + cardData.stats : "")
        + (!concealed && cardData.race ? "\n" + cardData.race + " / " + (cardData.attribute || "") : "")
        + (!concealed && cardData.changesText ? "\n" + cardData.changesText : "")
        + (!concealed && cardData.counterText ? "\n" + cardData.counterText : "")
    background: Rectangle {
        radius: 2
        color: tile.emptySlot ? "#151e29" : (tile.concealed ? "#202c3a" : "#283240")
        border.width: tile.chosen ? 4 : 1
        border.color: tile.chosen ? "#71dfc7"
                    : tile.selectable && !tile.activatable ? tile.operableColor : tile.hovered ? "#8b9db1" : tile.edgeColor
    }
    contentItem: Item {
        clip: true
        opacity: tile.setOnField && !tile.concealed ? 0.32 : 1
        Rectangle {
            visible: !tile.emptySlot && !tile.concealed && !tile.artworkReady
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
            height: 3
            radius: 1
            color: tile.cardColor
        }
        Image {
            id: artwork
            anchors.fill: parent
            anchors.margins: 1
            source: tile.concealed ? (client.assets.cover || "") : (tile.cardData.image || "")
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
            visible: status === Image.Ready
        }
        Column {
            visible: !tile.emptySlot && artwork.status !== Image.Ready
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
            anchors.verticalCenterOffset: tile.cardData.faceDown === true && !tile.concealed ? -5 : 0
            spacing: 5
            Text {
                visible: tile.concealed || !tile.compact || tile.height >= 60
                width: parent.width
                text: tile.concealed ? "?" : (tile.cardData.typeLabel || "卡片")
                color: tile.concealed ? "#687b92" : tile.cardColor
                font.pixelSize: tile.compact ? 11 : 13
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
            Text {
                visible: !tile.concealed && tile.showName
                width: parent.width
                text: tile.cardData.name || ""
                color: "#edf2f7"
                font.pixelSize: tile.compact ? 11 : 12
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: tile.compact ? (tile.height < 60 ? 2 : 3) : 4
                elide: Text.ElideRight
            }
        }
        Text {
            visible: tile.emptySlot
            anchors.centerIn: parent
            text: "+"
            color: "#334252"
            font.pixelSize: 18
        }
    }
    Rectangle {
        objectName: "cardSelectionOutline"
        anchors.fill: parent; color: "transparent"; radius: 2
        visible: tile.chosen || (tile.selectable && !tile.activatable)
        border.width: tile.chosen ? 4 : 1.8*tile.markerScale
        border.color: tile.chosen ? "#71dfc7" : tile.operableColor
    }
    Loader {
        objectName: "cardActivityLoader"
        anchors.fill: parent
        active: tile.visible && (tile.effectActive || (tile.activatable && !tile.chosen))
        sourceComponent: CardActivity { effectActive: tile.effectActive }
    }
}
