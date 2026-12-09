import "Theme.js" as Theme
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
    readonly property bool maskChoice: request.mode === "mask"
    readonly property bool counterChoice: request.mode === "counters"
    readonly property bool declarationChoice: request.mode === "declareCard"
    property var declarationMatches: []
    property var counterAmounts: []
    readonly property int counterTotal: counterAmounts.reduce((sum, value) => sum + value, 0)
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
    height: maskChoice ? Math.ceil((request.options || []).length / 4) * 46 + 115 : turnOrderChoice ? 220 : imageChoice ? 240 : request.revealedCards && request.revealedCards.length ? 420 : effectQuestion ? Math.min(400, effectText.implicitHeight + 150)
        : immediateChoice ? Math.min(470, Math.max(220, (request.options || []).length * 64 + 120)) : 470
    function syncRequest() {
        selected = []
        counterAmounts = (incomingRequest.options || []).map(() => 0)
        requestSerial = incomingRequest.serial === undefined ? -1 : incomingRequest.serial
        if(requestSerial >= 0 && autoOpen) { request = incomingRequest; open() }
        else close()
        if(requestSerial >= 0 && autoOpen && declarationChoice) {
            declarationInput.clear()
            declarationMatches=client.declarationSearch("")
            declarationInput.forceActiveFocus()
        }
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
                delegate: UiButton {
                    id: turnChoice
                    required property var modelData
                    required property int index
                    objectName: "turnOrderChoice-"+index
                    Layout.fillWidth: true; Layout.fillHeight: true
                    focusPolicy: Qt.NoFocus; Accessible.name: modelData.label
                    background: Rectangle {
                        radius: 8; color: turnChoice.down ? Theme.buttonDown : turnChoice.hovered ? Theme.buttonHover : Theme.button
                        border.width: turnChoice.hovered ? 2 : 1
                        border.color: turnChoice.hovered ? Theme.own : Theme.borderSoft
                        Rectangle {anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter; anchors.topMargin: 18; width: 28; height: 3; radius: 1.5; color: Theme.own}
                    }
                    contentItem: Column {
                        topPadding: 40; spacing: 12
                        Text {width: parent.width; text: turnChoice.modelData.label; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 26; color: Theme.text}
                        Text {width: parent.width; text: turnChoice.index===0 ? "我方先开始" : "对方先开始"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; color: Theme.muted}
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
                delegate: UiButton {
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
                        color: imageOption.down ? Theme.buttonDown : imageOption.hovered ? Theme.buttonHover : Theme.button
                        border.color: imageOption.hovered ? Theme.own : Theme.borderSoft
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
                            color: Theme.text; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter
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
            text: dialog.request.title || ""; wrapMode: Text.Wrap; color: Theme.text
        }
        RowLayout {
            visible: dialog.effectQuestion
            Repeater {
                model: dialog.effectQuestion ? (dialog.request.options || []) : []
                delegate: UiButton {
                    required property var modelData
                    required property int index
                    primary: index===0
                    objectName: "effectAnswer-" + index
                    text: modelData.label
                    onClicked: dialog.session.answer(dialog.requestSerial, [index])
                }
            }
        }
        Label { visible: !dialog.effectQuestion && !dialog.immediateChoice && !dialog.declarationChoice; text: "已选 " + (dialog.counterChoice ? dialog.counterTotal : dialog.selected.length) + " / " + (dialog.counterChoice ? dialog.request.counterRequired : (dialog.request.max || 1)); color: Theme.own }
        GridLayout {
            visible: dialog.maskChoice; Layout.fillWidth: true; columns: 4; rowSpacing: 6; columnSpacing: 6
            Repeater {
                model: dialog.maskChoice ? dialog.request.options : []
                delegate: UiButton {
                    required property var modelData
                    required property int index
                    objectName: "maskChoice-" + index
                    Layout.fillWidth: true; Layout.preferredHeight: 40
                    text: modelData.label; highlighted: dialog.selected.indexOf(index) >= 0
                    onClicked: {
                        if(dialog.requestSerial !== dialog.incomingRequest.serial) return
                        let values = dialog.selected.slice()
                        const at = values.indexOf(index)
                        if(at >= 0) values.splice(at, 1)
                        else if(values.length < dialog.request.max) values.push(index)
                        dialog.selected = values
                        if(values.length === dialog.request.max) dialog.session.answer(dialog.requestSerial, values)
                    }
                }
            }
        }
        GridView {
            visible: dialog.counterChoice; Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: 135; cellHeight: 225; model: dialog.counterChoice ? dialog.request.options : []
            ScrollBar.vertical: ScrollBar {}
            delegate: Column {
                required property var modelData
                required property int index
                width: 125; spacing: 4
                CardTile { width: 100; height: width * 254 / 177; anchors.horizontalCenter: parent.horizontalCenter; compact: true; cardData: client.cardInfo(modelData.code) }
                Text { width: parent.width; text: modelData.label; color: Theme.text; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                Row {
                    spacing: 4
                    UiButton { width: 36; height: 32; text: "−"; enabled: (dialog.counterAmounts[index] || 0) > 0; onClicked: dialog.adjustCounter(index, -1) }
                    Text { width: 43; height: 32; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; color: Theme.selected; text: (dialog.counterAmounts[index] || 0) + "/" + modelData.available }
                    UiButton { objectName: "counterPlus-"+index; width: 36; height: 32; text: "+"; enabled: (dialog.counterAmounts[index] || 0) < modelData.available; onClicked: dialog.adjustCounter(index, 1) }
                }
            }
        }
        ListView {
            id: choices
            visible: !dialog.effectQuestion && !dialog.imageChoice && !dialog.turnOrderChoice && !dialog.maskChoice && !dialog.counterChoice && !dialog.declarationChoice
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
                background: Rectangle {
                    radius: 6
                    color: choice.down ? Theme.buttonDown : choice.hovered ? Theme.buttonHover : Theme.input
                    border.color: choice.highlighted ? Theme.selected : Theme.borderSoft
                    border.width: choice.highlighted ? 2 : 1
                }
                contentItem: Text {
                    id: label
                    text: (choice.highlighted ? (dialog.request.mode === "sort" ? (dialog.selected.indexOf(choice.index) + 1) + ".  " : "✓  ") : "") + choice.modelData.label + (choice.modelData.description ? "\n" + choice.modelData.description : "")
                    color: choice.highlighted ? Theme.own : Theme.text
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
        TextField {
            id: declarationInput; objectName: "declarationInput"
            visible: dialog.declarationChoice; Layout.fillWidth: true
            placeholderText: "输入卡名或完整卡号"
            onTextChanged: if(dialog.declarationChoice) dialog.declarationMatches=client.declarationSearch(text)
        }
        Label {
            visible: dialog.declarationChoice && dialog.declarationMatches.length === 0; Layout.fillWidth: true; color: Theme.muted
            text: "没有符合条件的卡片"
        }
        ListView {
            visible: dialog.declarationChoice; Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            model: dialog.declarationMatches
            ScrollBar.vertical: ScrollBar {}
            delegate: ItemDelegate {
                required property var modelData
                objectName: "declareCard-"+modelData.code
                width: ListView.view.width; height: 48; text: modelData.name
                onHoveredChanged: if(hovered) client.inspectCode(modelData.code)
                onClicked: dialog.session.declareCard(dialog.requestSerial,modelData.code)
            }
        }
        Label { text: dialog.session.error; visible: text.length > 0; color: Theme.error; wrapMode: Text.Wrap; Layout.fillWidth: true }
        RowLayout {
            visible: !dialog.effectQuestion && !dialog.maskChoice && !dialog.counterChoice && !dialog.declarationChoice && (!dialog.immediateChoice || dialog.request.cancelable === true)
            UiButton {
                objectName: "sendResponseButton"
                visible: !dialog.immediateChoice
                text: "确认"
                enabled: dialog.selected.length >= (dialog.request.min || 0) && dialog.selected.length <= (dialog.request.max || 1)
                onClicked: dialog.session.answer(dialog.requestSerial, dialog.selected)
            }
            UiButton { text: dialog.request.cancelLabel || "取消选择"; visible: dialog.request.cancelable || false; onClicked: dialog.session.cancelRequest(dialog.requestSerial) }
            Item { Layout.fillWidth: true }
        }
    }
    function adjustCounter(index, delta) {
        if(requestSerial !== incomingRequest.serial) return
        let amounts = counterAmounts.slice()
        amounts[index] = Math.max(0, Math.min(request.options[index].available, amounts[index] + delta))
        counterAmounts = amounts
        if(counterTotal === request.counterRequired) session.answerCounters(requestSerial, amounts)
    }
}
