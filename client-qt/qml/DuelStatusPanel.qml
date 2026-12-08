import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: status
    property var info: ({})
    property bool live: false
    spacing: 3
    component PlayerLine: Rectangle {
        id: player
        property string playerName: ""
        property int life: 0
        property int relativePlayer: 0
        property color tint: "white"
        readonly property bool current: status.live && status.info.started && status.info.turn>0 && status.info.turnPlayer===relativePlayer
        readonly property bool first: status.live && (status.info.started || status.info.finished) && status.info.firstPlayer===relativePlayer
        property real displayedLife: life
        Behavior on displayedLife {
            enabled: status.info.lifeChangeMessage>0 && status.info.lifeChangePlayer===player.relativePlayer
            SequentialAnimation {
                PauseAnimation {duration: status.info.lifeChangeMessage===94 ? 0 : status.info.quickAnimation ? 200 : 500}
                NumberAnimation {duration: 167;easing.type: Easing.Linear}
            }
        }
        objectName: "playerFrame-" + relativePlayer
        implicitHeight: 24; radius: 4
        color: current ? "#e0254c45" : "#dc142130"
        border.color: current ? "#71dfc7" : "#41576b"
        Behavior on color { ColorAnimation { duration: 140 } }
        Rectangle {
            objectName: "timeBar-" + player.relativePlayer
            anchors.left: parent.left;anchors.bottom: parent.bottom
            visible: status.live && status.info.timeLimit>0
            width: parent.width*Math.max(0,Math.min(1,(player.relativePlayer===0?status.info.ownTime:status.info.opponentTime)/status.info.timeLimit))
            height: 2;color: status.info.timePlayer===player.relativePlayer ? "#82efcf" : "#617e95"
            Behavior on width {NumberAnimation {duration: 180}}
        }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 6; spacing: 5
            Rectangle { width: 6; height: 6; radius: 3; color: player.current ? "#8ef2cf" : "#526172" }
            Label { Layout.fillWidth: true; text: player.playerName; elide: Text.ElideRight; color: "#e5ecf4"; font.pixelSize: 12 }
            Label {
                objectName: "firstBadge-" + player.relativePlayer
                visible: status.live && (status.info.started || status.info.finished)
                text: player.first ? "先" : "后"; color: player.first ? "#f0d08a" : "#a9bdd0"; font.pixelSize: 11
                padding: 2; background: Rectangle { color: "#443c2b"; radius: 3 }
            }
            Label { text: status.live ? "LP " + Math.round(player.displayedLife) : "LP —"; color: player.tint; font.pixelSize: 16 }
        }
        HoverHandler { id: playerHover }
        ToolTip.visible: playerHover.hovered
        ToolTip.text: (relativePlayer===0 ? "我方 · " : "对方 · ") + playerName
            + (status.info.started || status.info.finished ? (first ? " · 先攻" : " · 后攻") : "") + (current ? " · 当前回合" : "")
        Accessible.name: playerName + (first ? "，先攻" : "") + (current ? "，当前回合" : "")
    }
    PlayerLine { Layout.fillWidth: true; relativePlayer: 1; playerName: status.info.opponentName || "对方"; life: status.info.opponentLP || 0; tint: "#e6b5ad" }
    PlayerLine { Layout.fillWidth: true; relativePlayer: 0; playerName: status.info.ownName || "我方"; life: status.info.ownLP || 0; tint: "#8cdcc6" }
    Label {
        objectName: "duelPhaseSummary"
        Layout.fillWidth: true; elide: Text.ElideRight; color: "#a6c5c4"; font.pixelSize: 12
        text: status.live ? (status.info.turn>0 ? "第 " + status.info.turn + " 回合 · " : "")
            + (status.info.phaseName || "等待开局") + (status.info.chains ? " · 连锁 " + status.info.chains : "") : "等待开局"
    }
}
