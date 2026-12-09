import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

Rectangle {
    id: panel
    required property var session
    property var entries: session.chatEntries
    color: Theme.panel; radius: 8; border.color: Theme.border
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 9; spacing: 8
        RowLayout {
            Layout.fillWidth: true
            Rectangle { width: 3; height: 14; radius: 1; color: Theme.own }
            Label { text: "聊天"; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.text }
            Item { Layout.fillWidth: true }
            UiButton {
                objectName: "sendTipButton"; text: "发送 tip"; implicitWidth: 70; implicitHeight: 25
                font.pixelSize: 11
                enabled: panel.session.active && panel.session.joined
                onClicked: panel.session.sendChat("/tip")
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderSoft; opacity: 0.5 }
        ListView {
            id: chatMessages; objectName: "chatMessages"
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 10
            model: panel.entries
            ScrollBar.vertical: ScrollBar {}
            property bool followingLatest: true
            function followLatest() { if(followingLatest) Qt.callLater(positionViewAtEnd) }
            onMovementStarted: followingLatest = false
            onMovementEnded: followingLatest = atYEnd
            onCountChanged: followLatest()
            // 长消息完成换行后高度才确定，重新贴底，避免最后一行被输入栏截住。
            onContentHeightChanged: followLatest()
            onHeightChanged: followLatest()
            delegate: ChatMessage {
                required property var modelData
                width: ListView.view.width - 8
                entry: modelData
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 6
            TextField {
                id: chatInput; objectName: "chatInput"
                Layout.fillWidth: true; Layout.minimumWidth: 0
                implicitHeight: 32; maximumLength: 255
                font.pixelSize: 12; color: Theme.text
                leftPadding: 9; rightPadding: 9
                placeholderText: panel.session.joined ? "输入消息" : "加入房间后聊天"
                enabled: panel.session.active && panel.session.joined
                background: Rectangle {
                    radius: 6; color: Theme.input
                    border.color: chatInput.activeFocus ? Theme.own : Theme.borderSoft
                }
                function sendMessage() { if(panel.session.sendChat(text)) clear() }
                onAccepted: sendMessage()
            }
            UiButton {
                objectName: "sendChatButton"; text: "发送"; implicitWidth: 52; implicitHeight: 32
                font.pixelSize: 12; primary: enabled
                enabled: chatInput.enabled && chatInput.text.trim().length > 0
                onClicked: chatInput.sendMessage()
            }
        }
    }
}
