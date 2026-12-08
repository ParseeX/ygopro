import QtQuick
import QtQuick.Controls

Item {
    id: field
    property var scene: ({})
    property var interaction: null
    property int phase: 0
    property bool live: false
    property var movingInstances: []
    function pointFor(location, target) {
        const p = location.player, l = location.location & 0x7f, s = location.sequence
        let x, y
        if(l === 4) {
            x = s >= 5 ? 308 + (p === 0 ? s - 5 : 6 - s) * 256 : 180 + (p === 0 ? s : 4 - s) * 128
            y = s >= 5 ? 328 : p === 0 ? 472 : 184
        } else if(l === 8 && s < 5) { x = 180 + (p === 0 ? s : 4 - s) * 128; y = p === 0 ? 616 : 40 }
        else if(l === 8 && s === 5) { x = p === 0 ? 38 : 858; y = p === 0 ? 472 : 184 }
        else if(l === 1) { x = p === 0 ? 858 : 38; y = p === 0 ? 616 : 40 }
        else if(l === 64) { x = p === 0 ? 38 : 858; y = p === 0 ? 616 : 40 }
        else if(l === 16) { x = p === 0 ? 858 : 38; y = p === 0 ? 472 : 184 }
        else if(l === 32) { x = p === 0 ? 858 : 38; y = 328 }
        else return null
        const point = plane.mapToItem(target, x + (l === 4 || (l === 8 && s < 5) ? 64 : 52), y + 64)
        const edge = plane.mapToItem(target, x + 80, y + 64), left = plane.mapToItem(target, x, y + 64)
        const w = Math.abs(edge.x - left.x)
        return {x: point.x - w / 2, y: point.y - w * 254 / 354, width: w,
            rotation: (p === 1 ? 180 : 0) - (l === 4 && (location.position & 12) ? 90 : 0)}
    }
    function phaseLabel(value) { return ({1:"DP",2:"SP",4:"M1",8:"BP",16:"BP",32:"BP",64:"BP",128:"BP",256:"M2",512:"EP"})[value] || "" }
    signal cardActivated(int instance, var anchor)
    function placeIndex(p, l, s) { return interaction ? interaction.placeOption(p, l, s) : -1 }
    // 原版 game.cpp：相机高度 7.8、后退 8.0，俯视角约 44.3°。
    // 所有场地区域共用一个投影，卡片先保持实体比例，再投影到桌面。
    readonly property real cameraDepth: Math.hypot(8, 7.8)
    readonly property real tiltSine: 7.8 / cameraDepth
    // 保留俯视角，将视点拉远以减轻两侧向内收拢，窗口大小不改变透视强度。
    readonly property real cameraDistanceScale: 1.8
    readonly property real depthRatio: 8 * 3.6 / (cameraDepth * cameraDepth * cameraDistanceScale)
    readonly property real perspective: 2 * depthRatio / (1 - depthRatio)
    readonly property real projectedHeight: 760 * tiltSine / (1 + depthRatio)
    readonly property real fitScale: Math.min(width / 1000, height / projectedHeight)

    Item {
        width: 1000 * field.fitScale
        height: field.projectedHeight * field.fitScale
        anchors.centerIn: parent
        Item {
            width: 1000; height: field.projectedHeight
            scale: field.fitScale
            transformOrigin: Item.TopLeft
            Item {
                id: plane
                objectName: "duelPlane"
                width: 1000; height: 760
                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -500 * field.perspective / 760, 0, 500 * field.perspective,
                                         0, field.projectedHeight / 760, 0, 0,
                                         0, 0, 1, 0,
                                         0, -field.perspective / 760, 0, 1 + field.perspective)
                }
                Rectangle {
                    x: 7; y: 10; width: 986; height: 740
                    radius: 10; color: "#81101c2a"; border.color: "#456078"; border.width: 2
                }
                Repeater {
                    model: [
                        {cards: field.scene.opponentSpells || [], y: 40, opponent: true, location: 8},
                        {cards: field.scene.opponentMonsters || [], y: 184, opponent: true, location: 4},
                        {cards: field.scene.extraMonsters || [], y: 328, extra: true, location: 4},
                        {cards: field.scene.ownMonsters || [], y: 472, location: 4},
                        {cards: field.scene.ownSpells || [], y: 616, location: 8}
                    ]
                    delegate: Item {
                        id: zoneRow
                        required property var modelData
                        y: modelData.y
                        width: plane.width; height: 128
                        Repeater {
                            model: zoneRow.modelData.cards
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property int placePlayer: zoneRow.modelData.extra
                                    ? (field.placeIndex(0, 4, index + 5) >= 0 ? 0 : 1) : (zoneRow.modelData.opponent ? 1 : 0)
                                readonly property int placeSequence: zoneRow.modelData.extra ? (placePlayer === 0 ? index + 5 : 6 - index) : index
                                readonly property int pick: field.placeIndex(placePlayer, zoneRow.modelData.location, placeSequence)
                                readonly property bool picked: !!field.interaction && field.interaction.placeChosen(placePlayer, zoneRow.modelData.location, placeSequence)
                                objectName: "fieldSlot-" + (zoneRow.modelData.extra ? "extra-" + index : placePlayer + "-" + zoneRow.modelData.location + "-" + index)
                                x: 180 + (zoneRow.modelData.extra ? index * 2 + 1 : zoneRow.modelData.opponent ? 4 - index : index) * 128
                                width: 128; height: 128
                                color: picked ? "#9663bca9" : pick >= 0 ? "#505cbaa4" : "#321a2b3a"
                                border.color: pick >= 0 ? "#ffff00" : zoneRow.modelData.extra ? "#84969e" : "#677f92"
                                border.width: 1.5
                                CardTile {
                                    anchors.centerIn: parent
                                    height: 116; width: height * 177 / 254
                                    visible: !cardData.empty && field.movingInstances.indexOf(cardData.instance) < 0
                                    cardData: modelData
                                    rotation: ((zoneRow.modelData.opponent || (zoneRow.modelData.extra && modelData.relativePlayer === 1)) ? 180 : 0)
                                        - (zoneRow.modelData.location === 4 && modelData.defensePosition ? 90 : 0)
                                    compact: true
                                    chosen: !!field.interaction && field.interaction.chosen(modelData.instance)
                                    selectable: !!field.interaction && field.interaction.selectable(modelData.instance)
                                    onClicked: field.cardActivated(modelData.instance, this)
                                }
                                MouseArea {
                                    anchors.fill: parent; z: 3
                                    enabled: parent.pick >= 0
                                    onClicked: field.interaction.activatePlace(parent.placePlayer, zoneRow.modelData.location, parent.placeSequence)
                                }
                                CardStatus {
                                    visible: field.movingInstances.indexOf(modelData.instance) < 0
                                    anchors.fill: parent; cardData: modelData; monsterZone: zoneRow.modelData.location === 4
                                    opponent: zoneRow.modelData.opponent === true || (zoneRow.modelData.extra === true && modelData.relativePlayer === 1)
                                    pendulumSide: index === 0 ? 0 : index === 4 ? 1 : -1
                                }
                            }
                        }
                    }
                }
                Repeater {
                    model: field.interaction ? field.interaction.phaseOptions : []
                    delegate: Button {
                        required property var modelData
                        required property int index
                        objectName: "phaseAction-" + modelData.index
                        x: index === 0 ? 448 : 716; y: 369; width: 100; height: 43
                        text: field.phaseLabel(modelData.phase); font.pixelSize: 22
                        ToolTip.visible: hovered; ToolTip.text: modelData.label
                        onClicked: field.interaction.send(modelData.index, field.interaction.request.serial)
                    }
                }
                Repeater {
                    model: [
                        {x: 38, y: 40, name: "卡组", back: true, player: 1, location: 1, count: (field.scene.opponentDeck || []).length},
                        {x: 858, y: 40, name: "额外", back: true, player: 1, location: 64, count: (field.scene.opponentExtra || []).length},
                        {x: 38, y: 616, name: "额外", back: true, player: 0, location: 64, count: (field.scene.ownExtra || []).length},
                        {x: 858, y: 616, name: "卡组", back: true, player: 0, location: 1, count: (field.scene.ownDeck || []).length},
                        {x: 38, y: 184, name: "墓地", player: 1, location: 16, cards: field.scene.opponentGrave || []},
                        {x: 38, y: 328, name: "除外", player: 1, location: 32, cards: field.scene.opponentBanished || []},
                        {x: 858, y: 328, name: "除外", player: 0, location: 32, cards: field.scene.ownBanished || []},
                        {x: 858, y: 472, name: "墓地", player: 0, location: 16, cards: field.scene.ownGrave || []}
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        x: modelData.x; y: modelData.y
                        width: 104; height: 128
                        objectName: "pile-" + modelData.player + "-" + modelData.location
                        readonly property var topCard: modelData.cards && modelData.cards.length ? modelData.cards[modelData.cards.length - 1] : ({empty: true})
                        readonly property bool actionable: !!field.interaction && field.interaction.zoneSelectable(modelData.player, modelData.location)
                        color: "#65142230"; border.color: actionable ? "#8ee4cd" : "#50687c"; border.width: actionable ? 2.5 : 1.5
                        MouseArea { anchors.fill: parent; enabled: parent.actionable; onClicked: field.interaction.activateZone(modelData.player, modelData.location) }
                        Image {
                            visible: modelData.back === true
                            anchors.centerIn: parent
                            height: 113; width: height * 177 / 254
                            source: client.assets.cover || ""
                            fillMode: Image.PreserveAspectFit; mipmap: true
                        }
                        CardTile {
                            anchors.centerIn: parent
                            height: 113; width: height * 177 / 254
                            cardData: parent.topCard; visible: !cardData.empty && field.movingInstances.indexOf(cardData.instance) < 0
                            rotation: modelData.player === 1 ? 180 : 0
                            compact: true
                            onClicked: field.cardActivated(cardData.instance, this)
                        }
                        Rectangle {
                            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 7 }
                            width: 82; height: 25; radius: 3; color: "#d0111e2b"
                            Text {
                                anchors.centerIn: parent
                                text: modelData.name + "  " + (modelData.cards ? modelData.cards.length : modelData.count || 0)
                                color: "#c3d1dc"; font.pixelSize: 14
                            }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: "DUEL FIELD"
                    color: "#708d9a"; font.pixelSize: 16; font.letterSpacing: 5
                }
                Repeater {
                    model: [
                        {x: 38, y: 472, cards: field.scene.ownSpecialSpells || [], opponent: false},
                        {x: 858, y: 184, cards: field.scene.opponentSpecialSpells || [], opponent: true}
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        x: modelData.x; y: modelData.y; width: 104; height: 128
                        readonly property int player: modelData.opponent ? 1 : 0
                        readonly property int pick: field.placeIndex(player, 8, 5)
                        objectName: "fieldSlot-" + player + "-8-5"
                        color: pick >= 0 ? "#505cbaa4" : "#65142230"; border.color: pick >= 0 ? "#8ee4cd" : "#50687c"
                        Text { anchors.centerIn: parent; text: "场地"; color: "#8b9eaf"; font.pixelSize: 14 }
                        CardTile {
                            anchors.centerIn: parent; height: 116; width: height * 177 / 254
                            cardData: modelData.cards.length ? modelData.cards[0] : ({empty: true})
                            visible: !cardData.empty && field.movingInstances.indexOf(cardData.instance) < 0; compact: true
                            rotation: modelData.opponent ? 180 : 0
                            chosen: !!field.interaction && field.interaction.chosen(cardData.instance)
                            selectable: !!field.interaction && field.interaction.selectable(cardData.instance)
                            onClicked: field.cardActivated(cardData.instance, this)
                        }
                        MouseArea { anchors.fill: parent; z: 3; enabled: parent.pick >= 0; onClicked: field.interaction.activatePlace(parent.player, 8, 5) }
                    }
                }
            }
        }
    }
}
