import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

AnimatedDialog {
    id: dialog
    objectName: "connectionDialog"
    closePolicy: Popup.CloseOnPressOutside
    title: "服务器与房间"
    modal: true
    width: 620; height: 560
    property var session: client.session
    Connections {
        target: dialog.session
        function onChanged() { if(dialog.session.inDuel) dialog.close() }
    }
    ColumnLayout {
        anchors.fill: parent
        spacing: 10
        Label {
            Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#b7c8d9"; font.pixelSize: 12
            text: "联机测试版：换备、指示物和卡名宣言仍未接入。"
        }
        GridLayout {
            columns: 2; Layout.fillWidth: true
            enabled: !dialog.session.active
            Label { text: "服务器" }
            TextField { id: address; objectName: "serverAddress"; Layout.fillWidth: true; text: "mygo.superpre.pro"; placeholderText: "服务器域名或 IP" }
            Label { text: "端口" }
            TextField { id: port; text: "888"; validator: IntValidator { bottom: 1; top: 65535 } }
            Label { text: "昵称" }
            TextField { id: nickname; objectName: "playerNickname"; Layout.fillWidth: true; maximumLength: 19; text: "Player" }
            Label { text: "房间／入房参数" }
            TextField { id: password; Layout.fillWidth: true; echoMode: TextInput.Normal; maximumLength: 19 }
            Label { text: "连接方式" }
            CheckBox { id: spectate; objectName: "spectateCheckBox"; text: "以观战方式加入"; checked: false }
        }
        RowLayout {
            Button { text: "连接"; enabled: !dialog.session.active; onClicked: { dialog.session.join(address.text, Number(port.text), nickname.text, password.text, spectate.checked); password.clear() } }
            Button { text: "断开"; enabled: dialog.session.active; onClicked: dialog.session.leave() }
            Label { text: dialog.session.status; color: "#83d8c1" }
        }
        Label { visible: dialog.session.error.length > 0; text: dialog.session.error; color: "#f4b6a7"; wrapMode: Text.Wrap; Layout.fillWidth: true }
        RowLayout {
            visible: dialog.session.joined && !dialog.session.inDuel
            Button { text: dialog.session.observer ? "成为决斗者" : "转为观战"; onClicked: dialog.session.setObserver(!dialog.session.observer) }
            Button { text: "选择卡组"; enabled: !dialog.session.observer && !dialog.session.ready; onClicked: deckDialog.open() }
            Button { text: dialog.session.ready ? "取消准备" : "准备"; enabled: !dialog.session.observer; onClicked: dialog.session.setReady(!dialog.session.ready) }
            Button { text: "开始"; visible: dialog.session.host; onClicked: dialog.session.startDuel() }
        }
        Repeater {
            model: dialog.session.joined ? dialog.session.players : []
            delegate: Label {
                required property var modelData
                text: (modelData.name || "空位") + (modelData.self ? "（我）" : "") + (modelData.ready ? " · 已准备" : " · 未准备")
                color: modelData.ready ? "#83d8c1" : "#c4d1df"
            }
        }
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            TextArea {
                text: dialog.session.messages.join("\n"); readOnly: true
                activeFocusOnPress: false; cursorVisible: false; cursorDelegate: Item {}
                wrapMode: TextEdit.Wrap; color: "#b7c8d9"; font.pixelSize: 12; background: null
            }
        }
        Button { text: "返回场地"; onClicked: dialog.close() }
    }
    FileDialog {
        id: deckDialog
        title: "选择本局卡组"
        nameFilters: ["YGOPro 卡组 (*.ydk)"]
        onAccepted: dialog.session.submitDeck(selectedFile)
    }
}
