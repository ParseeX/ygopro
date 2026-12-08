import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AnimatedDialog {
    id: dialog
    objectName: "responseDialog"
    property var session: client.session
    property bool autoOpen: true
    property var request: session.request
    property var selected: []
    property int requestSerial: -1
    readonly property bool effectQuestion: request.message === 12 || request.message === 13
    readonly property bool immediateChoice: request.min === 1 && request.max === 1
        && request.mode !== "tribute" && request.mode !== "sort"
    title: effectQuestion ? "效果确认" : (request.title || "等待操作")
    modal: false
    onOpened: client.playUiSound(request.localOnly ? "info" : "question")
    closePolicy: Popup.NoAutoClose
    width: effectQuestion ? 440 : 590
    height: request.revealedCards && request.revealedCards.length ? 420 : effectQuestion ? Math.min(400, effectText.implicitHeight + 150)
        : immediateChoice ? Math.min(470, Math.max(220, (request.options || []).length * 64 + 120)) : 470
    function syncRequest() {
        selected = []
        requestSerial = request.serial === undefined ? -1 : request.serial
        if(requestSerial >= 0 && autoOpen) open(); else close()
    }
    onRequestChanged: Qt.callLater(syncRequest)
    onAutoOpenChanged: Qt.callLater(syncRequest)
    ColumnLayout {
        anchors.fill: parent
        spacing: 10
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
            visible: !dialog.effectQuestion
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
            visible: !dialog.effectQuestion
            Button {
                objectName: "sendResponseButton"
                visible: !dialog.immediateChoice
                text: "确认"
                enabled: dialog.selected.length >= (dialog.request.min || 0) && dialog.selected.length <= (dialog.request.max || 1)
                onClicked: dialog.session.answer(dialog.requestSerial, dialog.selected)
            }
            Button { text: dialog.request.cancelLabel || "取消选择"; visible: dialog.request.cancelable || false; onClicked: dialog.session.cancelRequest(dialog.requestSerial) }
            Item { Layout.fillWidth: true }
            Button { text: "查看场地"; onClicked: dialog.close() }
        }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: if(dialog.effectQuestion) dialog.session.answer(dialog.requestSerial, [1]) }
    }
}
