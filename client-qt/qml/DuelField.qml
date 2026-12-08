import QtQuick
import QtQuick.Controls
import "CardGeometry.js" as Geometry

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
            y = s >= 5 ? 296 : p === 0 ? 424 : 168
        } else if(l === 8 && s < 5) { x = 180 + (p === 0 ? s : 4 - s) * 128; y = p === 0 ? 552 : 40 }
        else if(l === 8 && s === 5) { x = p === 0 ? 52 : 820; y = p === 0 ? 424 : 168 }
        else if(l === 1) { x = p === 0 ? 820 : 52; y = p === 0 ? 552 : 40 }
        else if(l === 64) { x = p === 0 ? 52 : 820; y = p === 0 ? 552 : 40 }
        else if(l === 16) { x = p === 0 ? 820 : 52; y = p === 0 ? 424 : 168 }
        else if(l === 32) { x = p === 0 ? 820 : 52; y = 296 }
        else return null
        const isPile = [1,16,32,64].indexOf(l) >= 0
        const key = (p === 0 ? "own" : "opponent") + ({1:"Deck",16:"Grave",32:"Banished",64:"Extra"})[l]
        const depth = isPile ? Geometry.stackDepth((scene[key] || []).length) : 0
        const lift = Geometry.stackLift(depth, x + 64, y + 64)
        const h = (isPile ? 113 : 116) * lift.scale, w = h * 177 / 254
        const cx = x + 64 + lift.x, cy = y + 64 + lift.y
        const angle = (p === 1 ? 180 : 0) - (l === 4 && (location.position & 12) ? 90 : 0)
        const flat = Geometry.rectangle(cx-w/2,cy-h/2,w,h,angle)
        return Geometry.pose(flat.corners.map(point => plane.mapToItem(target,point.x,point.y)),angle)
    }
    function phaseLabel(value) { return ({1:"DP",2:"SP",4:"M1",8:"BP",16:"BP",32:"BP",64:"BP",128:"BP",256:"M2",512:"EP"})[value] || "" }
    signal cardActivated(int instance, var anchor)
    function placeIndex(p, l, s) { return interaction ? interaction.placeOption(p, l, s) : -1 }
    // 中等倾斜，保留卡桌纵深，同时避免卡面过度压扁。
    readonly property real tiltSine: Math.cos(28 * Math.PI / 180)
    readonly property real depthRatio: 0.07
    readonly property real perspective: 2 * depthRatio / (1 - depthRatio)
    readonly property real projectedHeight: 720 * tiltSine / (1 + depthRatio)
    readonly property real fitScale: Math.min(width / 1000, height / projectedHeight)
    function depthScale(y) { return 1 / (1 + perspective * (1 - y / 720)) }
    // 列表卡面保持正向，宽度采用对应场上卡堆中心处的投影比例。
    function zoneCardHeight(player, location) {
        const centerY = location === 16 ? (player === 0 ? 488 : 232) : 360
        return 113 * depthScale(centerY) * fitScale
    }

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
                width: 1000; height: 720
                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(1, -500 * field.perspective / 720, 0, 500 * field.perspective,
                                         0, field.projectedHeight / 720, 0, 0,
                                         0, 0, 1, 0,
                                         0, -field.perspective / 720, 0, 1 + field.perspective)
                }
                Rectangle {
                    x: 7; y: 10; width: 986; height: 700
                    radius: 10; color: "#81101c2a"; border.color: "#456078"; border.width: 2
                }
                FieldGrid { anchors.fill: parent }
                Repeater {
                    model: [
                        {cards: field.scene.opponentSpells || [], y: 40, opponent: true, location: 8},
                        {cards: field.scene.opponentMonsters || [], y: 168, opponent: true, location: 4},
                        {cards: field.scene.extraMonsters || [], y: 296, extra: true, location: 4},
                        {cards: field.scene.ownMonsters || [], y: 424, location: 4},
                        {cards: field.scene.ownSpells || [], y: 552, location: 8}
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
                                color: picked ? "#9663bca9" : pick >= 0 ? "#505cbaa4" : "transparent"
                                border.color: pick >= 0 ? "#ffff00" : zoneRow.modelData.extra ? "#84969e" : "#677f92"
                                border.width: pick >= 0 ? 1.5 : 0
                                antialiasing: true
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
                                    activatable: !!field.interaction && field.interaction.activatable(modelData.instance)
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
                Label {
                    objectName: "currentPhaseIndicator"
                    visible: field.live && text.length > 0
                    x: 180 + (128 - width) / 2; y: 296 + (128 - height) / 2
                    width: 100; height: 43
                    text: field.phaseLabel(field.phase); font.pixelSize: 22
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    color: "#a6c5c4"
                    background: Rectangle { color: "#d020303d"; border.color: "#526a7b"; radius: 2 }
                    Accessible.name: "当前阶段 " + text
                }
                Repeater {
                    model: field.interaction ? field.interaction.phaseOptions : []
                    delegate: Button {
                        required property var modelData
                        objectName: "phaseAction-" + modelData.index
                        // EP 始终占右格，BP/M2 占中格；可选项数量和顺序不改变按钮位置。
                        x: (modelData.phase === 512 ? 692 : 436) + (128 - width) / 2
                        y: 296 + (128 - height) / 2; width: 100; height: 43
                        text: field.phaseLabel(modelData.phase); font.pixelSize: 22
                        ToolTip.visible: hovered; ToolTip.text: modelData.label
                        onClicked: field.interaction.send(modelData.index, field.interaction.request.serial)
                    }
                }
                Repeater {
                    model: [
                        {x: 52, y: 40, name: "卡组", back: true, player: 1, location: 1, count: (field.scene.opponentDeck || []).length},
                        {x: 820, y: 40, name: "额外", back: true, player: 1, location: 64, count: (field.scene.opponentExtra || []).length},
                        {x: 52, y: 552, name: "额外", back: true, player: 0, location: 64, count: (field.scene.ownExtra || []).length},
                        {x: 820, y: 552, name: "卡组", back: true, player: 0, location: 1, count: (field.scene.ownDeck || []).length},
                        {x: 52, y: 168, name: "墓地", player: 1, location: 16, cards: field.scene.opponentGrave || []},
                        {x: 52, y: 296, name: "除外", player: 1, location: 32, cards: field.scene.opponentBanished || []},
                        {x: 820, y: 296, name: "除外", player: 0, location: 32, cards: field.scene.ownBanished || []},
                        {x: 820, y: 424, name: "墓地", player: 0, location: 16, cards: field.scene.ownGrave || []}
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        x: modelData.x; y: modelData.y
                        width: 128; height: 128
                        objectName: "pile-" + modelData.player + "-" + modelData.location
                        readonly property var topCard: modelData.cards && modelData.cards.length ? modelData.cards[modelData.cards.length - 1] : ({empty: true})
                        readonly property bool actionable: !!field.interaction && field.interaction.zoneSelectable(modelData.player, modelData.location)
                        color: "transparent"; border.color: "#8ee4cd"; border.width: actionable ? 2.5 : 0
                        antialiasing: true
                        MouseArea { anchors.fill: parent; enabled: parent.actionable; onClicked: field.interaction.activateZone(modelData.player, modelData.location) }
                        CardPile {
                            objectName: "cardPile-" + modelData.player + "-" + modelData.location
                            anchors.centerIn: parent
                            height: 113; width: height * 177 / 254
                            fieldCenterX: modelData.x + 64; fieldCenterY: modelData.y + 64
                            count: modelData.cards ? modelData.cards.length : modelData.count || 0
                            topCard: parent.topCard; back: modelData.back === true; opponent: modelData.player === 1
                            moving: field.movingInstances.indexOf(topCard.instance) >= 0
                            activatable: !!field.interaction && (modelData.back
                                ? field.interaction.zoneActivatable(modelData.player, modelData.location)
                                : field.interaction.activatable(topCard.instance))
                            onActivated: (instance, anchor) => {
                                if(parent.actionable) field.interaction.activateZone(modelData.player,modelData.location)
                                else if(instance) field.cardActivated(instance,anchor)
                            }
                        }
                        Rectangle {
                            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 7 }
                            width: 82; height: 25; color: "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: modelData.name + "  " + (modelData.cards ? modelData.cards.length : modelData.count || 0)
                                color: "#c3d1dc"; font.pixelSize: 14
                                style: Text.Outline; styleColor: "#101722"
                            }
                        }
                    }
                }
                Repeater {
                    model: [
                        {x: 52, y: 424, cards: field.scene.ownSpecialSpells || [], opponent: false},
                        {x: 820, y: 168, cards: field.scene.opponentSpecialSpells || [], opponent: true}
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        x: modelData.x; y: modelData.y; width: 128; height: 128
                        readonly property int player: modelData.opponent ? 1 : 0
                        readonly property int pick: field.placeIndex(player, 8, 5)
                        objectName: "fieldSlot-" + player + "-8-5"
                        color: pick >= 0 ? "#505cbaa4" : "transparent"; border.color: "#8ee4cd"
                        border.width: pick >= 0 ? 1.5 : 0; antialiasing: true
                        Text { anchors.centerIn: parent; text: "场地"; color: "#8b9eaf"; font.pixelSize: 14 }
                        CardTile {
                            anchors.centerIn: parent; height: 116; width: height * 177 / 254
                            cardData: modelData.cards.length ? modelData.cards[0] : ({empty: true})
                            visible: !cardData.empty && field.movingInstances.indexOf(cardData.instance) < 0; compact: true
                            rotation: modelData.opponent ? 180 : 0
                            chosen: !!field.interaction && field.interaction.chosen(cardData.instance)
                            selectable: !!field.interaction && field.interaction.selectable(cardData.instance)
                            activatable: !!field.interaction && field.interaction.activatable(cardData.instance)
                            onClicked: field.cardActivated(cardData.instance, this)
                        }
                        MouseArea { anchors.fill: parent; z: 3; enabled: parent.pick >= 0; onClicked: field.interaction.activatePlace(parent.player, 8, 5) }
                    }
                }
            }
        }
    }
}
