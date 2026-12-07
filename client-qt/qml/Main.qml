import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ApplicationWindow {
    id: window
    width: 1440
    height: 940
    minimumWidth: 1100
    minimumHeight: 760
    visible: true
    title: "YGOPro · Qt Quick 开发版"
    color: "#101722"
    font.family: "Microsoft YaHei UI"
    font.pixelSize: 13
    palette.window: "#18212e"
    palette.windowText: "#e5ecf4"
    palette.base: "#111a26"
    palette.text: "#e5ecf4"
    palette.button: "#27364a"
    palette.buttonText: "#e5ecf4"
    palette.highlight: "#71dfc7"
    palette.highlightedText: "#10251f"
    readonly property var scene: client.scene
    readonly property var session: client.session

    component ActionButton: Button {
        id: action
        property bool primary: false
        implicitHeight: 34
        leftPadding: 14
        rightPadding: 14
        hoverEnabled: true
        background: Rectangle {
            radius: 6
            color: !action.enabled ? "#202b39" : action.primary ? (action.down ? "#54b99f" : "#71dfc7")
                 : action.hovered ? "#34465c" : "#263448"
            border.color: action.activeFocus ? "#b5f3e6" : "transparent"
        }
        contentItem: Text {
            text: action.text
            color: !action.enabled ? "#758499" : action.primary ? "#10251f" : "#e5ecf4"
            font: action.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    onActiveChanged: if(!active) timingControls.releaseKeys()
    FocusScope {
    anchors.fill: parent
    focus: true
    Keys.forwardTo: [timingControls]
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Label { text: "YGOPro"; font.pixelSize: 24; font.weight: Font.DemiBold; color: "#edf5fc" }
            Rectangle { width: 1; height: 20; color: "#354254" }
            Label { text: client.liveMode ? "对战界面" : "交互预览"; color: "#a2b4c8" }
            Item { Layout.fillWidth: true }
            Label { text: "●  " + window.session.status; color: "#9aafc5"; font.pixelSize: 12 }
            ActionButton { objectName: "connectButton"; text: "联机"; onClicked: connectionDialog.open() }
            ActionButton { objectName: "searchButton"; text: "查找卡片"; enabled: client.cardCount > 0; onClicked: searchDialog.open() }
            ActionButton { text: "资源目录"; enabled: !window.session.active; onClicked: folderDialog.open() }
        }

        Rectangle {
            visible: client.error.length > 0
            Layout.fillWidth: true
            implicitHeight: errorLabel.implicitHeight + 24
            radius: 8; color: "#49332c"
            Label {
                id: errorLabel
                anchors.fill: parent; anchors.margins: 12
                text: client.error + "\n请通过右上角“资源目录”选择包含 cards.cdb 的 YGOPro 文件夹。"
                wrapMode: Text.Wrap; color: "#f5d4c1"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14
            ColumnLayout {
                Layout.preferredWidth: Math.max(166, Math.min(252, window.width * 0.145))
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 12
                ZonePanel {
                    objectName: "opponentGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "对方墓地"; subtitle: "公开区域"
                    cards: window.scene.opponentGrave || []
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
                ZonePanel {
                    objectName: "opponentBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "对方除外"; subtitle: "里侧卡片保留背面"
                    cards: window.scene.opponentBanished || []
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 700
                Layout.fillHeight: true
                color: "#101a27"
                radius: 8
                border.color: "#2e4153"
                clip: true
                Image {
                    anchors.fill: parent
                    source: client.assets.background || ""
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.3
                }
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: window.session.info.opponentName || "对方"; color: "#d3dce5"; font.weight: Font.DemiBold }
                        Label { text: client.liveMode ? "LP " + window.session.info.opponentLP : "LP —"; color: "#e6b5ad"; font.pixelSize: 20 }
                        Item { Layout.fillWidth: true }
                        Label { text: client.liveMode ? "回合 " + window.session.info.turn + " · " + window.session.info.phaseName + " · 连锁 " + window.session.info.chains : "本地示例场面"; color: "#a0b4c7"; font.pixelSize: 11 }
                    }
                    RowLayout {
                        visible: client.liveMode
                        Layout.fillWidth: true
                        TimingControls { id: timingControls; enabled: window.session.inDuel && !window.session.observer }
                        Label { Layout.fillWidth: true; text: window.session.eventText; elide: Text.ElideRight; color: "#d7e5f1"; font.pixelSize: 12 }
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.preferredHeight: Math.min(70, window.height * 0.065)
                        label: "手牌"; cards: window.scene.opponentHand || []
                        reverseCards: true
                        interaction: duelInteraction
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }
                    DuelField {
                        objectName: "duelField"
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.minimumHeight: 180
                        scene: window.scene
                        interaction: duelInteraction
                        phase: window.session.info.phase || 0
                        live: client.liveMode
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }
                    FieldRow {
                        objectName: "ownHandRow"
                        Layout.fillWidth: true; Layout.preferredHeight: Math.min(164, window.height * 0.13)
                        label: "手牌"; cards: window.scene.ownHand || []
                        selectedInstances: client.selectedInstances
                        selectionActive: client.selecting
                        interaction: duelInteraction
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: window.session.info.ownName || "我方"; color: "#d3dce5"; font.weight: Font.DemiBold }
                        Label { text: client.liveMode ? "LP " + window.session.info.ownLP : "LP —"; color: "#8cdcc6"; font.pixelSize: 20 }
                        Item { Layout.fillWidth: true }
                        Repeater {
                            model: duelInteraction.utilityOptions
                            delegate: ActionButton {
                                required property var modelData
                                objectName: "utilityAction-" + modelData.index
                                text: modelData.label
                                onClicked: duelInteraction.send(modelData.index, window.session.request.serial)
                            }
                        }
                        Label { text: "手牌 " + (window.scene.ownHand || []).length; color: "#a0b4c7"; font.pixelSize: 11 }
                    }
                }
            }
            ColumnLayout {
                Layout.preferredWidth: Math.max(166, Math.min(252, window.width * 0.145))
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 12
                ZonePanel {
                    objectName: "ownBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "我方除外"; subtitle: "除外区域"
                    cards: window.scene.ownBanished || []
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
                ZonePanel {
                    objectName: "ownGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "我方墓地"; subtitle: "公开区域"
                    cards: window.scene.ownGrave || []
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
            }
        }

        Rectangle {
            objectName: "cardInformationPanel"
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(164, Math.min(196, window.height * 0.21))
            color: "#1a2533"
            radius: 10
            border.color: "#314054"
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 18
                CardTile {
                    Layout.preferredHeight: Math.max(132, Math.min(164, window.height * 0.21 - 32))
                    Layout.preferredWidth: Layout.preferredHeight * 177 / 254
                    cardData: client.detail
                    enabled: false
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: 7
                    Label {
                        objectName: "detailName"
                        Layout.fillWidth: true
                        text: client.detail.name || "选择一张卡片"
                        color: "#eef5fb"; font.pixelSize: 20; font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        Layout.fillWidth: true
                        text: [client.detail.typeLabel, client.detail.attribute, client.detail.race, client.detail.stats].filter(x => !!x).join("  ·  ")
                        color: "#a9bdd0"; font.pixelSize: 12; elide: Text.ElideRight
                    }
                    ScrollView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        clip: true
                        contentWidth: availableWidth
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        TextArea {
                            readOnly: true
                            selectByMouse: true
                            text: client.detail.text || "载入本地卡库后，即可查看卡片效果。"
                            textFormat: TextEdit.PlainText
                            wrapMode: TextEdit.Wrap
                            color: "#d4e0ec"
                            font.pixelSize: 14
                            padding: 0
                            background: null
                        }
                    }
                }
                Rectangle { Layout.fillHeight: true; width: 1; color: "#344458" }
                ColumnLayout {
                    Layout.preferredWidth: 252; Layout.fillHeight: true
                    spacing: 10
                    Label { text: client.liveMode ? window.session.status : client.selecting ? "选择手牌  ·  " + client.selectedCount + " / 2" : "选卡交互"; color: "#71dfc7"; font.weight: Font.DemiBold }
                    Label {
                        Layout.fillWidth: true
                        text: client.liveMode ? (window.session.error || window.session.request.title || "等待服务器消息") : client.feedback
                        wrapMode: Text.Wrap
                        color: "#b7c8d9"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillHeight: true }
                    Label {
                        visible: client.liveMode && duelInteraction.handlesRequest
                        text: duelInteraction.commandRequest ? "点击卡片选择操作，或点击额外卡组。"
                            : duelInteraction.chainRequest ? (duelInteraction.chainChoosing
                                ? (duelInteraction.declineOption ? "点击高亮卡片选择效果；右键返回连锁询问。" : "点击高亮卡片选择必须发动的效果。") : "请选择是否连锁。")
                            : duelInteraction.placeRequest ? "点击高亮区域放置卡片。" : "点击高亮卡片选择 · 已选 " + duelInteraction.selected.length
                        wrapMode: Text.Wrap; Layout.fillWidth: true; color: "#8ee4cd"; font.pixelSize: 12
                    }
                    RowLayout {
                        visible: client.liveMode && (duelInteraction.cardRequest || duelInteraction.placeRequest)
                        ActionButton { text: "确认"; enabled: duelInteraction.canConfirm; onClicked: duelInteraction.confirm() }
                        ActionButton { text: window.session.request.cancelLabel || "取消"; visible: window.session.request.cancelable === true; onClicked: window.session.cancelRequest(window.session.request.serial) }
                        ActionButton { text: "卡图选卡"; visible: duelInteraction.cardRequest; onClicked: duelInteraction.showChoices() }
                    }
                    RowLayout {
                        visible: client.liveMode && duelInteraction.chainChoosing
                        ActionButton { text: "返回询问"; visible: !!duelInteraction.declineOption; onClicked: duelInteraction.askChain() }
                        ActionButton { text: "卡图选卡"; visible: duelInteraction.chainOptions.some(o => !duelInteraction.onBoard(o)); onClicked: duelInteraction.showChoices() }
                    }
                    ActionButton { visible: client.liveMode && window.session.request.serial !== undefined && !duelInteraction.handlesRequest; text: "处理当前操作"; primary: true; onClicked: responseDialog.open() }
                    RowLayout {
                        visible: !client.liveMode
                        ActionButton {
                            objectName: "beginSelectionButton"
                            visible: !client.selecting
                            text: "体验选卡"; primary: true
                            enabled: client.cardCount > 0
                            onClicked: client.beginSelection()
                        }
                        ActionButton {
                            objectName: "confirmSelectionButton"
                            visible: client.selecting
                            text: "确认选择"; primary: true
                            enabled: client.canConfirm
                            onClicked: client.confirmSelection()
                        }
                        ActionButton {
                            visible: client.selecting
                            text: "取消"
                            onClicked: client.cancelSelection()
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Label { text: client.liveMode ? (window.session.observer ? "观战连接" : "测试版对战连接") : "开发版  ·  本地示例场面"; color: "#8195ab"; font.pixelSize: 11 }
            Item { Layout.fillWidth: true }
            Label { text: "本地卡库 " + client.cardCount + " 张"; color: "#8195ab"; font.pixelSize: 11 }
        }
    }

    ConnectionDialog { id: connectionDialog; anchors.centerIn: parent }
    DuelInteraction { id: duelInteraction; objectName: "duelInteraction"; anchors.fill: parent; z: 100 }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: duelInteraction.cancelOrFinish() }
    Shortcut { sequence: "Escape"; enabled: duelInteraction.handlesRequest; onActivated: duelInteraction.cancelOrFinish() }
    ResponseDialog {
        autoOpen: !duelInteraction.handlesRequest
        id: responseDialog; anchors.centerIn: parent
    }
    FolderDialog {
        id: folderDialog
        title: "选择 YGOPro 资源目录"
        onAccepted: client.loadData(selectedFolder)
    }
    Dialog {
        id: searchDialog
        objectName: "cardSearchDialog"
        title: "查找卡片"
        anchors.centerIn: parent
        width: Math.min(720, window.width - 80)
        height: Math.min(600, window.height - 80)
        modal: true
        footer: DialogButtonBox {
            ActionButton { text: "关闭"; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
            onRejected: searchDialog.close()
        }
        property var matches: []
        onOpened: { matches = client.search(searchInput.text); searchInput.forceActiveFocus() }
        ColumnLayout {
            anchors.fill: parent
            spacing: 12
            TextField {
                id: searchInput
                objectName: "cardSearchInput"
                Layout.fillWidth: true
                placeholderText: "输入卡名或完整卡号"
                onTextChanged: searchDialog.matches = client.search(text)
            }
            Label { text: "最多显示 100 个结果；点击后在底部查看详情。"; color: "#9cafc2"; font.pixelSize: 12 }
            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                model: searchDialog.matches
                ScrollBar.vertical: ScrollBar {}
                delegate: ItemDelegate {
                    required property var modelData
                    objectName: "search-result-" + modelData.code
                    width: ListView.view.width
                    height: 48
                    text: modelData.name + "  ·  " + modelData.code
                    onClicked: { client.inspectCode(modelData.code); searchDialog.close() }
                }
            }
        }
    }
    Dialog {
        id: duelResult
        objectName: "duelResultDialog"
        anchors.centerIn: parent
        title: window.session.info.winner === 2 ? "平局" : window.session.observer
            ? ((window.session.info.winner === 0 ? window.session.info.ownName : window.session.info.opponentName) || "获胜方") + " 获胜"
            : window.session.info.winner === 0 ? "我方胜利" : "对方胜利"
        width: 360
        Label { text: "本局决斗已结束。" }
        footer: DialogButtonBox {
            ActionButton { text: "确定"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
            onAccepted: duelResult.close()
        }
        Connections {
            target: window.session
            function onChanged() {
                if(window.session.info.finished && !duelResult.shown) { duelResult.shown = true; duelResult.open() }
                else if(!window.session.info.finished) { duelResult.shown = false; duelResult.close() }
            }
        }
        property bool shown: false
    }
    }
}
