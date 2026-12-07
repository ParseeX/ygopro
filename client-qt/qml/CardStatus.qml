import QtQuick

// 数字保持朝向玩家，不随卡片的守备旋转；颜色沿用原版 DrawStatus。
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
    function valueColor(value, base) { return value > base ? "#ffff00" : value < base ? "#ff2090" : "#ffffff" }
    Row {
        visible: status.monster
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
        Text { objectName: "fieldAttack-" + (status.cardData.instance || 0); text: status.number(status.cardData.attack); color: status.valueColor(status.cardData.attack, status.cardData.baseAttack); font.pixelSize: 20; style: Text.Outline; styleColor: "#111824" }
        Text { text: "/"; color: "white"; font.pixelSize: 20; style: Text.Outline; styleColor: "#111824" }
        Text { objectName: "fieldDefense-" + (status.cardData.instance || 0); text: status.link ? "L" + status.number(status.cardData.link) : status.number(status.cardData.defense); color: status.link ? "#99ffff" : status.valueColor(status.cardData.defense, status.cardData.baseDefense); font.pixelSize: 20; style: Text.Outline; styleColor: "#111824" }
    }
    Text {
        objectName: "fieldLevel-" + (status.cardData.instance || 0)
        visible: status.monster && !status.link
        text: (status.xyz ? "R" : "L") + status.number(status.xyz ? status.cardData.rank : status.cardData.level)
        color: status.xyz ? "#ff80ff" : (Number(status.cardData.type) & 0x1000) !== 0 ? "#ffff00" : "white"
        font.pixelSize: 18; style: Text.Outline; styleColor: "#111824"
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
        anchors.right: parent.right; anchors.top: parent.top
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
