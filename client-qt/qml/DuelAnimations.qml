import QtQuick
import "Theme.js" as Theme
import QtQuick.Controls
import "CardGeometry.js" as Geometry

// 场面消息由 DuelSession 按原版顺序调度；这一层只呈现当前事件，不接收点击。
Item {
    id: animationSurface
    enabled: false
    property var locate: function(location) { return null }
    property point presentationCenter: Qt.point(width/2, height/2)
    property var flights: []
    property double hintedZones: 0
    Timer {id: zoneHintTimer;interval: 667;onTriggered: animationSurface.hintedZones=0}
    readonly property var chainLinks: client.session.info.chainLinks || []
    readonly property int activeCount: flights.length
    readonly property bool presentationBusy: activeCount > 0 || bannerAnimation.running
    readonly property var movingInstances: flights.map(f => f.instance).filter(id => id > 0)
    function displayCard(raw) {
        if(!raw || !raw.code || raw.known === false || (raw.location===1 || raw.location===64) && raw.faceDown) return {code: 0, kind: "hidden", known: false, empty: false}
        return Object.assign({}, client.cardInfo(raw.code), raw)
    }
    function smooth(value) {
        const t=Math.max(0,Math.min(1,value))
        return t*t*(3-2*t)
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
        hintedZones=0;zoneHintTimer.stop()
    }
    function play(event) {
        if(event.kind === "banner") {
            if(event.resetOverlays)for(const flight of flights.slice())if(flight.motion==="overlayHold")finish(flight)
            banner.text = event.text
            banner.duration = event.duration || 700
            bannerAnimation.restart()
            return
        }
        if(event.kind === "chainSolve" || event.kind === "lifeSet") return
        if(event.kind === "zones") {hintedZones=event.mask;zoneHintTimer.interval=event.duration || 667;zoneHintTimer.restart();return}
        if(event.kind === "showCard") {
            if(!event.card || !event.card.code) return
            const show=showCardComponent.createObject(animationSurface,{card:displayCard(event.card),style:event.style || "activate",number:event.number || 0,duration:event.duration || 500})
            if(show)flights=flights.concat([show])
            return
        }
        if(event.kind === "rps") {
            const result=rpsComponent.createObject(animationSurface,{own:event.own,opponent:event.opponent,duration:event.duration || 1000})
            if(result)flights=flights.concat([result])
            return
        }
        if(event.kind === "life") {
            const amount=lifeComponent.createObject(animationSurface,{text:event.text,color:event.color,opponent:event.player===1,duration:event.duration || 667})
            if(amount)flights=flights.concat([amount])
            return
        }
        const start = locate(event.from), end = locate(event.to)
        const from = start ? Geometry.normalized(start) : null, to = end ? Geometry.normalized(end) : null
        if(!from || !to) return
        if(event.kind === "attack") {
            const arrow = attackComponent.createObject(animationSurface, {from: from, to: to})
            if(arrow) flights = flights.concat([arrow])
            return
        }
        const instance = event.card ? event.card.instance || 0 : 0
        for(const flight of flights.slice()) if(instance && flight.instance === instance) finish(flight)
        // 批量刷新只保留有限的短动画，避免观战快进产生积压。
        while(flights.length >= 256) finish(flights[0])
        const knownSet=!!event.card.code && event.card.known!==false && !!event.card.faceDown && [4,8].indexOf(event.to.location)>=0
        const turnToSet=knownSet && (event.kind==="move" || event.kind==="position")
            && !([4,8].indexOf(event.from.location)>=0 && !!event.fromCard.faceDown)
        const flight = cardComponent.createObject(animationSurface, {
            from: from, to: to, instance: instance,
            initialCard: displayCard(event.fromCard), finalCard: displayCard(event.card),
            duration: event.duration || 320, delay: event.delay || 0, motion: event.kind,
            opponentSource: event.from.player===1 && event.from.location===2,
            opponentTarget: event.to.player===1 && event.to.location===2,
            handLanding: event.kind==="move" && event.from.player===1 && event.from.location===2 && [4,8].indexOf(event.to.location)>=0,
            knownSet: knownSet,
            flip: turnToSet || !knownSet
                && (event.kind === "position" && !!event.fromCard.faceDown !== !!event.card.faceDown
                || event.from.location === 1 && event.to.location === 2 && event.card.known !== false && !!event.card.code
                || event.from.player===1 && event.from.location===2 && [4,8].indexOf(event.to.location)>=0 && event.card.known !== false && !!event.card.code)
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
            readonly property alias presentedCard: flyingCard
            property var initialCard
            property var finalCard
            property bool flip: false
            property bool knownSet: false
            property bool opponentSource: false
            property bool opponentTarget: false
            property bool handLanding: false
            // 所有状态由同一个进度驱动，避免换面与位移使用两个计时器产生跳帧。
            readonly property real travelProgress: animationSurface.smooth(handLanding ? (progress-0.35)/0.65 : progress)
            readonly property real flipProgress: animationSurface.smooth(handLanding ? progress/0.35 : progress)
            readonly property real revealProgress: progress<0.25 ? animationSurface.smooth(progress/0.25)
                : progress>0.75 ? 1-animationSurface.smooth((progress-0.75)/0.25) : 1
            readonly property real faceTurn: motion==="reveal" ? revealProgress : flip ? flipProgress : 1
            readonly property bool showingFinal: motion==="reveal" || flip ? faceTurn>=0.5 : true
            readonly property real faceAngle: motion==="reveal" || flip ? (faceTurn<0.5 ? 180*faceTurn : 180*faceTurn-180) : 0
            readonly property real sourceOpacity: initialCard.kind!=="hidden"
                && (opponentSource || initialCard.faceDown && [4,8].indexOf(initialCard.location)>=0) ? 0.32 : 1
            readonly property real targetOpacity: finalCard.kind!=="hidden" && (opponentTarget || knownSet) ? 0.32 : 1
            readonly property real shownOpacity: {
                if(motion==="reveal")return showingFinal ? 1 : opponentSource && progress>0.75 ? targetOpacity : sourceOpacity
                // 在牌面侧向观众的瞬间切到落场样式，已知盖牌不经过普通卡背。
                if(knownSet)return !flip || showingFinal ? targetOpacity : sourceOpacity
                if(flip)return showingFinal ? targetOpacity : sourceOpacity
                if(motion==="shuffleHand" && progress<0.8)return initialCard.kind==="hidden" ? 1 : sourceOpacity
                return sourceOpacity+(targetOpacity-sourceOpacity)*travelProgress
            }
            property string motion: "move"
            property int duration: 320
            property int delay: 0
            property real progress: 0
            readonly property var pose: {
                const value=Geometry.interpolate(from,to,travelProgress)
                let dx=0
                if(motion==="peek" || motion==="reveal")dx=Math.sin(progress*Math.PI)*25
                else if(motion==="shuffle")dx=Math.sin(progress*Math.PI*10)*(12+(instance%7))*Math.sin(progress*Math.PI)
                else if(motion==="shuffleHand" || motion==="shuffleSet")dx=(animationSurface.width/2-value.center.x)*Math.sin(progress*Math.PI)
                return Geometry.pose(value.corners.map(p=>({x:p.x+dx,y:p.y})),value.rotation)
            }
            width: 177; height: 254
            z: finalCard.location===128 ? -1 : 0
            opacity: motion==="appear" ? progress : motion==="disappear" ? 1-progress : motion==="target" ? 0.15+0.85*Math.abs(Math.cos(progress*Math.PI*3)) : 1
            transform: Matrix4x4 { matrix: Geometry.matrix(flight.pose.corners) }
            CardTile {
                id: flyingCard
                anchors.fill: parent; compact: true
                faceOpacity: flight.shownOpacity
                cardData: flight.knownSet ? flight.finalCard
                    : (flight.motion==="shuffleHand" || flight.motion==="shuffleSet") && flight.progress<0.8 ? flight.initialCard
                    : flight.showingFinal || flight.motion==="reveal" && flight.opponentSource && flight.progress>0.75 ? flight.finalCard : flight.initialCard
                effectActive: flight.motion==="highlight" || flight.motion==="target" || flight.motion==="reveal"
                transform: Rotation { id: faceRotation; origin.x: flyingCard.width / 2; origin.y: flyingCard.height / 2; axis.y: 1; axis.x: 0; axis.z: 0; angle: flight.faceAngle }
            }
            SequentialAnimation {
                id: travel
                objectName: "cardFlightTravel"
                PauseAnimation {duration: flight.delay}
                NumberAnimation { target: flight; property: "progress"; from: 0; to: 1; duration: flight.duration; easing.type: Easing.Linear }
                onFinished: animationSurface.finish(flight)
            }
            Component.onCompleted: if(motion!=="overlayHold")travel.start()
        }
    }
    Repeater {
        model: animationSurface.chainLinks.length>1 || client.session.info.drawSingleChain ? animationSurface.chainLinks : []
        delegate: Item {
            id: chain
            required property var modelData
            required property int index
            readonly property var point: animationSurface.locate(modelData)
            readonly property int overlap: animationSurface.chainLinks.slice(0,index).filter(c=>c.player===modelData.player && c.location===modelData.location && c.sequence===modelData.sequence).length
            x: point ? Geometry.normalized(point).center.x-width/2+overlap*18 : 0
            y: point ? Geometry.normalized(point).center.y-height/2-overlap*18 : 0
            width: 34; height: 34; visible: !!point && !modelData.solved
            Rectangle {
                anchors.fill: parent; color: "#603b5966"; radius: 8; border.width: 3; border.color: Theme.active
                NumberAnimation on rotation {from: 0;to: 360;duration: 2200;loops: Animation.Infinite;running: chain.visible}
            }
            Text {anchors.centerIn: parent;text: chain.modelData.number;color: "white";font.pixelSize: 22;style: Text.Outline;styleColor: "#142738"}
            SequentialAnimation on opacity {
                loops: 5;running: chain.modelData.resolving===true
                NumberAnimation {to: 0;duration: 50}
                NumberAnimation {to: 1;duration: 50}
            }
        }
    }
    Component {
        id: showCardComponent
        Item {
            id: show
            objectName: "effectCardDisplay"
            property int instance: 0
            property var card
            property string style
            property int number: 0
            property int duration: 500
            property real progress: 0
            width: height*177/254; height: Math.min(300,animationSurface.height*0.36)
            x: animationSurface.presentationCenter.x-width/2
            y: animationSurface.presentationCenter.y-height/2
            CardTile {
                anchors.fill: parent;cardData: show.card;compact: true
                transform: Rotation {origin.x: show.width/2;origin.y: show.height/2;axis.x: 1;axis.y: 0;axis.z: 0;angle: show.style==="summon" ? 90*(1-animationSurface.smooth(show.progress)) : 0}
            }
            Text {
                anchors.centerIn: parent;visible: show.style==="negate" || show.style==="turnCounter"
                text: show.style==="negate" ? "⊘" : String(show.number)
                font.pixelSize: show.width*(1.3-show.progress*0.4);color: show.style==="negate" ? "#ff6e72" : "#f5eee1"
                style: Text.Outline;styleColor: "#223448"
            }
            NumberAnimation on progress {from: 0;to: 1;duration: show.duration;onFinished: animationSurface.finish(show)}
        }
    }
    Component {
        id: rpsComponent
        Item {
            id: result
            anchors.fill: parent
            property int instance: 0
            property int own: 0
            property int opponent: 0
            property int duration: 1000
            property real progress: 0
            readonly property string outcome: own===opponent ? "平局 · 再来一次" : (own-opponent+3)%3===1 ? "猜拳胜利" : "对方猜拳胜利"
            Rectangle {
                width: 380;height: 252;radius: 12;color: Theme.panelRaised;border.color: Theme.border
                x: animationSurface.presentationCenter.x-width/2
                y: animationSurface.presentationCenter.y-height/2
                opacity: Math.min(1,result.progress*10)
                scale: 0.96+0.04*Math.min(1,result.progress*10)
                Text {anchors.horizontalCenter: parent.horizontalCenter;y: 18;text: result.outcome;color: Theme.text;font.pixelSize: 24;font.bold: true}
                Repeater {
                    model: [result.own,result.opponent]
                    delegate: Item {
                        required property int modelData
                        required property int index
                        width: 110;height: 140;x: index===0 ? 40 : 230;y: 58
                        HandGesture {id: hand;anchors.fill: parent;gesture: parent.modelData}
                        Text {visible: hand.status!==Image.Ready;anchors.centerIn: parent;text: ["?","剪刀","石头","布"][parent.modelData] || "?";color: Theme.text;font.pixelSize: 30}
                        Text {anchors.horizontalCenter: parent.horizontalCenter;y: 150;text: index===0 ? "我方" : "对方";color: Theme.muted;font.pixelSize: 15}
                    }
                }
                Text {anchors.centerIn: parent;text: "VS";color: Theme.gold;font.pixelSize: 20}
            }
            NumberAnimation on progress {from: 0;to: 1;duration: result.duration;onFinished: animationSurface.finish(result)}
        }
    }
    Component {
        id: lifeComponent
        Text {
            id: amount
            property int instance: 0
            property bool opponent: false
            property int duration: 667
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height*(opponent?0.28:0.64)
            font.pixelSize: 34;font.bold: true;style: Text.Outline;styleColor: "#142332"
            SequentialAnimation on opacity {
                PauseAnimation {duration: Math.max(0,amount.duration-167)}
                NumberAnimation {to: 0;duration: 167}
                onFinished: animationSurface.finish(amount)
            }
        }
    }
    Component {
        id: attackComponent
        Item {
            id: arrow
            property var from
            property var to
            property int instance: 0
            property real flow: 0
            x: from.center.x; y: from.center.y
            width: Math.hypot(to.center.x - x, to.center.y - y); height: 6
            rotation: Math.atan2(to.center.y - y, to.center.x - x) * 180 / Math.PI
            transformOrigin: Item.Left
            Rectangle { anchors.fill: parent; color: Theme.gold; radius: 3 }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "▶"; font.pixelSize: 24; color: Theme.available }
            NumberAnimation on flow {from: 0;to: 1;duration: 300;loops: Animation.Infinite}
            Repeater {
                model: 3
                Text {required property int index;x: ((arrow.flow+index/3)%1)*Math.max(0,arrow.width-18);anchors.verticalCenter: parent.verticalCenter;text: "›";font.pixelSize: 22;color: Theme.number}
            }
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
        property int duration: 700
        property real slide: 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: slide
        y: parent.height * 0.36
        opacity: 0; padding: 12
        font.pixelSize: 26; color: Theme.text
        background: Rectangle { color: Theme.badge; radius: 6; border.color: Theme.own }
    }
    SequentialAnimation {
        id: bannerAnimation
        ParallelAnimation {
            NumberAnimation { target: banner; property: "opacity"; from: 0;to: 1; duration: Math.min(100,banner.duration/4) }
            NumberAnimation { target: banner; property: "slide";from: 80;to: 0;duration: Math.min(100,banner.duration/4) }
        }
        PauseAnimation { duration: banner.duration-Math.min(100,banner.duration/4)-Math.min(180,banner.duration/4) }
        ParallelAnimation {
            NumberAnimation { target: banner; property: "opacity"; to: 0; duration: Math.min(180,banner.duration/4) }
            NumberAnimation { target: banner; property: "slide";to: -80;duration: Math.min(180,banner.duration/4) }
        }
    }
}
