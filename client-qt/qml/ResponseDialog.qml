import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AnimatedDialog {
    id: dialog
    objectName: "responseDialog"
    property var session: client.session
    property bool autoOpen: true
    readonly property var incomingRequest: session.request
    // 请求发送后仍保留本次展示，避免退出动画中途切成空请求的文字和尺寸。
    property var request: ({})
    property var selected: []
    property int requestSerial: -1
    readonly property bool effectQuestion: request.message === 12 || request.message === 13
    readonly property bool imageChoice: request.mode === "rps" || request.mode === "position"
    readonly property bool turnOrderChoice: request.mode === "turnOrder"
    readonly property bool immediateChoice: request.min === 1 && request.max === 1
        && request.mode !== "tribute" && request.mode !== "sort"
    title: effectQuestion ? "效果确认" : (request.title || "等待操作")
    modal: false
    onOpened: client.playUiSound(request.localOnly ? "info" : "question")
    closePolicy: Popup.NoAutoClose
    rightClickEnabled: requestSerial >= 0 && requestSerial === incomingRequest.serial
        && (effectQuestion || request.cancelable === true)
    onRightClicked: {
        if(requestSerial !== request.serial)return
        if(effectQuestion)session.answer(requestSerial,[1])
        else if(request.cancelable)session.cancelRequest(requestSerial)
    }
    width: turnOrderChoice ? 420 : imageChoice ? Math.max(330, (request.options || []).length * 146 + 28) : effectQuestion ? 440 : 590
    height: turnOrderChoice ? 220 : imageChoice ? 240 : request.revealedCards && request.revealedCards.length ? 420 : effectQuestion ? Math.min(400, effectText.implicitHeight + 150)
        : immediateChoice ? Math.min(470, Math.max(220, (request.options || []).length * 64 + 120)) : 470
    function syncRequest() {
        selected = []
        requestSerial = incomingRequest.serial === undefined ? -1 : incomingRequest.serial
        if(requestSerial >= 0 && autoOpen) { request = incomingRequest; open() }
        else close()
    }
    onIncomingRequestChanged: Qt.callLater(syncRequest)
    onAutoOpenChanged: Qt.callLater(syncRequest)
    ColumnLayout {
        enabled: dialog.requestSerial >= 0 && dialog.requestSerial === dialog.incomingRequest.serial
        anchors.fill: parent
        spacing: 10
        RowLayout {
            visible: dialog.turnOrderChoice; Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
            Repeater {
                model: dialog.turnOrderChoice ? (dialog.request.options || []) : []
                delegate: Button {
                    id: turnChoice
                    required property var modelData
                    required property int index
                    objectName: "turnOrderChoice-"+index
                    Layout.fillWidth: true; Layout.fillHeight: true
                    focusPolicy: Qt.NoFocus; Accessible.name: modelData.label
                    background: Rectangle {
                        radius: 8; color: turnChoice.down ? "#325469" : turnChoice.hovered ? "#2b4154" : "#223243"
                        border.width: turnChoice.hovered ? 2 : 1
                        border.color: turnChoice.hovered ? "#83d8c1" : "#415467"
                        Rectangle {anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter; anchors.topMargin: 18; width: 28; height: 3; radius: 1.5; color: "#83d8c1"}
                    }
                    contentItem: Column {
                        topPadding: 40; spacing: 12
                        Text {width: parent.width; text: turnChoice.modelData.label; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 26; color: "#edf5fb"}
                        Text {width: parent.width; text: turnChoice.index===0 ? "我方先开始" : "对方先开始"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; color: "#a9bdd0"}
                    }
                    onClicked: if(dialog.requestSerial===dialog.request.serial)dialog.session.answer(dialog.requestSerial,[index])
                }
            }
        }
        RowLayout {
            visible: dialog.imageChoice
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            spacing: 10
            Repeater {
                model: dialog.imageChoice ? (dialog.request.options || []) : []
                delegate: Button {
                    id: imageOption
                    required property var modelData
                    required property int index
                    objectName: "imageOption-" + index
                    Layout.preferredWidth: 136
                    Layout.preferredHeight: 168
                    Accessible.name: modelData.label
                    focusPolicy: Qt.NoFocus
                    background: Rectangle {
                        radius: 5
                        color: imageOption.down ? "#325469" : imageOption.hovered ? "#2b4154" : "#223243"
                        border.color: imageOption.hovered ? "#83d8c1" : "#415467"
                    }
                    contentItem: Column {
                        spacing: 8
                        Item {
                            width: parent.width; height: 128
                            HandGesture {
                                objectName: "gestureImage-" + imageOption.index
                                anchors.centerIn: parent; width: 116; height: 116
                                gesture: imageOption.index + 1
                                visible: dialog.request.mode === "rps"
                            }
                            CardTile {
                                objectName: "positionCard-" + imageOption.index
                                anchors.centerIn: parent; width: 82; height: 82*254/177
                                visible: dialog.request.mode === "position"
                                compact: true; enabled: false
                                rotation: (imageOption.modelData.position & 12) ? -90 : 0
                                cardData: (imageOption.modelData.position & 10)
                                    ? {kind: "hidden", known: false, faceDown: true}
                                    : client.cardInfo(imageOption.modelData.code || 0)
                            }
                        }
                        Text {
                            width: parent.width; text: imageOption.modelData.label
                            color: "#e5edf5"; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter
                        }
                    }
                    onClicked: if(dialog.requestSerial === dialog.request.serial)
                        dialog.session.answer(dialog.requestSerial, [index])
                }
            }
        }
        GridView {
            visible: (dialog.request.revealedCards || []).length>0
            Layout.fillWidth: true;Layout.preferredHeight: 230;clip: true
            cellWidth: 110;cellHeight: 150;model: dialog.request.revealedCards || []
            ScrollBar.vertical: ScrollBar {}
            delegate: CardTile {
                required property var modelData
                width: 96;height: width*254/177;compact: true
                cardData: client.cardInfo(modelData.code)
                onHoveredChanged: if(hovered)client.inspectCode(modelData.code)
            }
        }
        Label {
            id: effectText
            visible: dialog.effectQuestion; Layout.fillWidth: true
            text: dialog.request.title || ""; wrapMode: Text.Wrap; color: "#e5edf5"
        }
        RowLayout {
            visible: dialog.effectQuestion
            Repeater {
                model: dialog.effectQuestion ? (dialog.request.options || []) : []
                delegate: Button {
                    required property var modelData
                    required property int index
                    objectName: "effectAnswer-" + index
                    text: modelData.label
                    onClicked: dialog.session.answer(dialog.requestSerial, [index])
                }
            }
        }
        Label { visible: !dialog.effectQuestion && !dialog.immediateChoice; text: "已选 " + dialog.selected.length + " / " + (dialog.request.max || 1); color: "#83d8c1" }
        ListView {
            id: choices
            visible: !dialog.effectQuestion && !dialog.imageChoice && !dialog.turnOrderChoice
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true
            model: dialog.request.options || []
            spacing: 5
            ScrollBar.vertical: ScrollBar {}
            delegate: ItemDelegate {
                id: choice
                required property var modelData
                required property int index
                objectName: "responseOption-" + index
                width: ListView.view.width
                height: Math.max(58, label.implicitHeight + 20)
                highlighted: dialog.selected.indexOf(index) >= 0
                contentItem: Text {
                    id: label
                    text: (choice.highlighted ? (dialog.request.mode === "sort" ? (dialog.selected.indexOf(choice.index) + 1) + ".  " : "✓  ") : "") + choice.modelData.label + (choice.modelData.description ? "\n" + choice.modelData.description : "")
                    color: choice.highlighted ? "#8ee4cd" : "#e5edf5"
                    wrapMode: Text.Wrap; font.pixelSize: 14
                }
                onClicked: {
                    if(dialog.requestSerial !== dialog.request.serial) return
                    if(dialog.immediateChoice) {
                        dialog.session.answer(dialog.requestSerial, [index])
                        return
                    }
                    let values = dialog.selected.slice()
                    const at = values.indexOf(index)
                    if(at >= 0) values.splice(at, 1)
                    else if(dialog.request.max === 1) values = [index]
                    else if(values.length < dialog.request.max) values.push(index)
                    dialog.selected = values
                    if(modelData.code) client.inspectCode(modelData.code)
                }
            }
        }
        Label { text: dialog.session.error; visible: text.length > 0; color: "#f4b6a7"; wrapMode: Text.Wrap; Layout.fillWidth: true }
        RowLayout {
            visible: !dialog.effectQuestion && (!dialog.immediateChoice || dialog.request.cancelable === true)
            Button {
                objectName: "sendResponseButton"
                visible: !dialog.immediateChoice
                text: "确认"
                enabled: dialog.selected.length >= (dialog.request.min || 0) && dialog.selected.length <= (dialog.request.max || 1)
                onClicked: dialog.session.answer(dialog.requestSerial, dialog.selected)
            }
            Button { text: dialog.request.cancelLabel || "取消选择"; visible: dialog.request.cancelable || false; onClicked: dialog.session.cancelRequest(dialog.requestSerial) }
            Item { Layout.fillWidth: true }
        }
    }
}
