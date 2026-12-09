import QtQuick

// 数值使用紧凑深色底标，保持朝向玩家；对手的攻守显示在卡片外侧。
Item {
    id: status
    property var cardData: ({})
    property bool monsterZone: true
    property bool opponent: false
    property int pendulumSide: -1
    readonly property bool known: !!cardData.code && !cardData.empty && cardData.known !== false
    readonly property bool visibleStatus: known && !(opponent && cardData.faceDown)
    readonly property bool monster: monsterZone && visibleStatus && (Number(cardData.type) & 1) !== 0
    readonly property bool link: (Number(cardData.type) & 0x4000000) !== 0
    readonly property bool xyz: (Number(cardData.type) & 0x800000) !== 0
    function number(value) { return value === undefined || value < 0 ? "?" : String(value) }
    function valueColor(value, base) { return value > base ? "#86efac" : value < base ? "#ff8e9e" : "#f3f6fa" }
    Rectangle {
        visible: status.monster
        anchors.horizontalCenter: parent.horizontalCenter
        y: status.opponent ? 0 : parent.height-height
        width: statsRow.width+12; height: statsRow.height+6
        radius: 6; color: "#dc0c1420"; border.color: "#64708090"; border.width: 0.6
        Row {
            id: statsRow; anchors.centerIn: parent; spacing: 3
            Text { objectName: "fieldAttack-" + (status.cardData.instance || 0); text: status.number(status.cardData.attack); color: status.valueColor(status.cardData.attack, status.cardData.baseAttack); font.pixelSize: 18 }
            Text { text: "/"; color: "#93a4b8"; font.pixelSize: 18 }
            Text { objectName: "fieldDefense-" + (status.cardData.instance || 0); text: status.link ? "Link" + status.number(status.cardData.link) : status.number(status.cardData.defense); color: status.link ? "#86d9ff" : status.valueColor(status.cardData.defense, status.cardData.baseDefense); font.pixelSize: 18 }
        }
    }
    Rectangle {
        visible: status.monster && !status.link
        y: status.opponent ? parent.height-height : 0
        width: levelText.width+10; height: levelText.height+5
        radius: 6; color: "#dc0c1420"; border.color: "#64708090"; border.width: 0.6
        Text {
            id: levelText; anchors.centerIn: parent
            objectName: "fieldLevel-" + (status.cardData.instance || 0)
            text: (status.xyz ? "R" : "L") + status.number(status.xyz ? status.cardData.rank : status.cardData.level)
            color: status.xyz ? "#e8b6ff" : "#f3f6fa"
            font.pixelSize: 16
        }
    }
    Text {
        objectName: "fieldScale-" + (status.cardData.instance || 0)
        visible: status.visibleStatus && !status.monsterZone && status.pendulumSide >= 0 && !status.cardData.equipped
            && !status.cardData.faceDown && (Number(status.cardData.type) & 0x1000000) !== 0
            && status.cardData.lscale !== undefined && status.cardData.rscale !== undefined
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
        text: String((status.pendulumSide === 0 ? status.cardData.lscale : status.cardData.rscale) ?? "?")
        color: "#ffffff"; font.pixelSize: 20; style: Text.Outline; styleColor: "#111824"
    }
    Text {
        visible: status.visibleStatus && !status.cardData.faceDown && ((Number(status.cardData.status) & 0x4000001) !== 0)
        anchors.centerIn: parent
        text: "×"; color: "#ff5959"; font.pixelSize: 40; style: Text.Outline; styleColor: "#111824"
    }
    Text {
        objectName: "fieldCounters-" + (status.cardData.instance || 0)
        visible: status.visibleStatus && text.length > 0
        anchors.right: parent.right; y: status.opponent ? parent.height-height : 0
        text: {
            let labels = []
            if(status.cardData.overlayCount) labels.push("素材 " + status.cardData.overlayCount)
            if(status.cardData.counterText) labels.push(status.cardData.counterText)
            return labels.join("\n")
        }
        color: "#ffff00"; font.pixelSize: 15; style: Text.Outline; styleColor: "#111824"
    }
    Text {
        objectName: "fieldChanges-" + (status.cardData.instance || 0)
        visible: status.visibleStatus && !status.cardData.faceDown && text.length > 0
        y: 23; width: parent.width
        text: status.cardData.changesText || ""
        color: "#99ffff"; font.pixelSize: 12; wrapMode: Text.Wrap
        style: Text.Outline; styleColor: "#111824"
    }
}
