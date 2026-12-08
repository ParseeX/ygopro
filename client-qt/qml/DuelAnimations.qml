import QtQuick
import QtQuick.Controls

// 动画不阻塞服务器消息，也不接收点击；输入仍作用于最新的真实场面。
Item {
    id: animationSurface
    enabled: false
    property var locate: function(location) { return null }
    property var flights: []
    readonly property int activeCount: flights.length
    readonly property var movingInstances: flights.map(f => f.instance).filter(id => id > 0)
    function displayCard(raw) {
        if(!raw || !raw.code || raw.known === false) return {code: 0, kind: "hidden", known: false, empty: false}
        return Object.assign({}, client.cardInfo(raw.code), raw)
    }
    function finish(flight) {
        flights = flights.filter(f => f !== flight)
        flight.destroy()
    }
    function clear() {
        const previous = flights
        flights = []
        for(const flight of previous) flight.destroy()
        bannerAnimation.stop(); banner.opacity = 0
    }
    function play(event) {
        if(event.kind === "banner") {
            banner.text = event.text
            bannerAnimation.restart()
            return
        }
        const from = locate(event.from), to = locate(event.to)
        if(!from || !to) return
        if(event.kind === "attack") {
            const arrow = attackComponent.createObject(animationSurface, {from: from, to: to})
            if(arrow) flights = flights.concat([arrow])
            return
        }
        const instance = event.card ? event.card.instance || 0 : 0
        for(const flight of flights.slice()) if(instance && flight.instance === instance) finish(flight)
        // 批量刷新只保留有限的短动画，避免观战快进产生积压。
        while(flights.length >= 24) finish(flights[0])
        const flight = cardComponent.createObject(animationSurface, {
            from: from, to: to, instance: instance,
            initialCard: displayCard(event.fromCard), finalCard: displayCard(event.card),
            flip: event.kind === "position" && !!event.fromCard.faceDown !== !!event.card.faceDown
                || event.from.location === 1 && event.to.location === 2
        })
        if(flight) flights = flights.concat([flight])
    }
    Component {
        id: cardComponent
        Item {
            id: flight
            property var from
            property var to
            property int instance: 0
            property var initialCard
            property var finalCard
            property bool flip: false
            x: from.x; y: from.y; width: from.width; height: width * 254 / 177
            rotation: from.rotation || 0
            transformOrigin: Item.Center
            CardTile {
                id: flyingCard
                anchors.fill: parent; compact: true
                cardData: flight.flip ? flight.initialCard : flight.finalCard
                transform: Rotation { id: faceRotation; origin.x: flyingCard.width / 2; origin.y: flyingCard.height / 2; axis.y: 1; axis.x: 0; axis.z: 0 }
            }
            ParallelAnimation {
                id: travel
                NumberAnimation { target: flight; property: "x"; to: flight.to.x; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: flight; property: "y"; to: flight.to.y; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: flight; property: "width"; to: flight.to.width; duration: 260 }
                NumberAnimation { target: flight; property: "rotation"; to: flight.to.rotation || 0; duration: 260 }
                SequentialAnimation {
                    NumberAnimation { target: faceRotation; property: "angle"; from: 0; to: flight.flip ? 90 : 0; duration: 100 }
                    ScriptAction { script: { flyingCard.cardData = flight.finalCard; faceRotation.angle = flight.flip ? -90 : 0 } }
                    NumberAnimation { target: faceRotation; property: "angle"; to: 0; duration: 160 }
                }
                onFinished: animationSurface.finish(flight)
            }
            Component.onCompleted: travel.start()
        }
    }
    Component {
        id: attackComponent
        Item {
            id: arrow
            property var from
            property var to
            property int instance: 0
            x: from.x + from.width / 2; y: from.y + from.width * 254 / 354
            width: Math.hypot(to.x + to.width / 2 - x, to.y + to.width * 254 / 354 - y); height: 6
            rotation: Math.atan2(to.y + to.width * 254 / 354 - y, to.x + to.width / 2 - x) * 180 / Math.PI
            transformOrigin: Item.Left
            Rectangle { anchors.fill: parent; color: "#ffb85b"; radius: 3 }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "▶"; font.pixelSize: 24; color: "#ffe0a0" }
            SequentialAnimation on opacity {
                NumberAnimation { from: 0; to: 1; duration: 90 }
                PauseAnimation { duration: 200 }
                NumberAnimation { to: 0; duration: 180 }
                onFinished: animationSurface.finish(arrow)
            }
        }
    }
    Label {
        id: banner
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.36
        opacity: 0; padding: 12
        font.pixelSize: 26; color: "#edf5fc"
        background: Rectangle { color: "#d0192b3b"; radius: 6; border.color: "#7bbbaa" }
    }
    SequentialAnimation {
        id: bannerAnimation
        NumberAnimation { target: banner; property: "opacity"; to: 1; duration: 100 }
        PauseAnimation { duration: 420 }
        NumberAnimation { target: banner; property: "opacity"; to: 0; duration: 180 }
    }
}
