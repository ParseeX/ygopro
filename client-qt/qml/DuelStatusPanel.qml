import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: status
    property var info: ({})
    property bool live: false
    spacing: 3
    component PlayerLine: RowLayout {
        property string playerName: ""
        property int life: 0
        property color tint: "white"
        property real displayedLife: life
        Behavior on displayedLife { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Label { Layout.fillWidth: true; text: parent.playerName; elide: Text.ElideRight; color: "#e5ecf4" }
        Label { text: status.live ? "LP " + Math.round(parent.displayedLife) : "LP —"; color: parent.tint; font.pixelSize: 19 }
    }
    PlayerLine { Layout.fillWidth: true; playerName: status.info.opponentName || "对方"; life: status.info.opponentLP || 0; tint: "#e6b5ad" }
    PlayerLine { Layout.fillWidth: true; playerName: status.info.ownName || "我方"; life: status.info.ownLP || 0; tint: "#8cdcc6" }
    Label {
        objectName: "duelTurnSummary"
        Layout.fillWidth: true; elide: Text.ElideRight; color: "#b9cddd"
        text: status.live && status.info.turn > 0
            ? "第 " + status.info.turn + " 回合 · " + (status.info.turnPlayer === 0 ? (status.info.ownName || "我方") : (status.info.opponentName || "对方"))
            : "等待开局"
    }
    Label {
        objectName: "duelFirstPlayer"
        Layout.fillWidth: true; elide: Text.ElideRight; color: "#b9cddd"
        text: status.live && (status.info.started || status.info.finished)
            ? "先攻：" + (status.info.firstPlayer === 0 ? (status.info.ownName || "我方") : (status.info.opponentName || "对方")) : "先攻：待确定"
    }
    Label {
        objectName: "duelPhaseSummary"
        Layout.fillWidth: true; elide: Text.ElideRight; color: "#8ee4cd"
        text: status.live ? (status.info.phaseName || "准备对局") + " · 连锁 " + (status.info.chains || 0) : "本地示例场面"
    }
}
