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
    property int waitTick: 0
    Timer {interval: 500;repeat: true;running: window.session.inDuel && window.session.info.waiting===true;onTriggered: window.waitTick=(window.waitTick+1)%3}
    readonly property real informationHeight: 184 + Math.min(24, Math.max(0, (height - 760) * 0.04))
    // 四个侧栏统一按我方墓地的尺寸略微缩小，不随各区域的场上深度变化。
    readonly property real sideCardHeight: duelField.zoneCardHeight(0, 16) * 0.95

    readonly property real sidePanelWidth: Math.max(230, (width - 44 - Math.max(470, (duelStage.height - 12) * 1000 / duelStage.sceneHeight + 12)) / 2)

    component ActionButton: Button {
        id: action
        property bool primary: false
        implicitHeight: 32
        leftPadding: 14
        rightPadding: 14
        hoverEnabled: true
        onPressed: client.playUiSound("button")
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

    Item {
    anchors.fill: parent
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Label { text: "YGOPro"; font.pixelSize: 20; font.weight: Font.DemiBold; color: "#edf5fc" }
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
                anchors.fill: parent; anchors.margins: 6
                text: client.error + "\n请通过右上角“资源目录”选择包含 cards.cdb 的 YGOPro 文件夹。"
                wrapMode: Text.Wrap; color: "#f5d4c1"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            ColumnLayout {
                Layout.preferredWidth: window.sidePanelWidth
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 10
                ZonePanel {
                    objectName: "opponentGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1.25
                    title: "对方墓地"
                    cardHeight: window.sideCardHeight
                    cards: window.scene.opponentGrave || []
                    movingInstances: duelAnimations.movingInstances
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
                ZonePanel {
                    objectName: "opponentBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                    title: "对方除外"
                    cardHeight: window.sideCardHeight
                    cards: window.scene.opponentBanished || []
                    movingInstances: duelAnimations.movingInstances
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }

            }
            Rectangle {
                id: duelStage
                objectName: "duelStage"
                Layout.fillWidth: true
                Layout.preferredWidth: 700
                Layout.fillHeight: true
                // 同一物理尺寸；立起的对手手牌按其落脚边缘的深度投影，不能用怪兽区深度。
                readonly property real ownHandSize: 116
                readonly property real opponentHandSize: 116 * duelField.depthScale(10)
                readonly property real sceneHeight: duelField.projectedHeight + ownHandSize + opponentHandSize - 45
                readonly property real sceneScale: Math.min((width - 12) / 1000, (height - 12) / sceneHeight)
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
                DuelStatusPanel {
                    id: fieldStatus; objectName: "fieldStatusPanel"
                    anchors.left: parent.left; anchors.top: parent.top; anchors.leftMargin: 10; anchors.topMargin: 2
                    width: Math.min(236, Math.max(196, duelStage.width * 0.27)); z: 5
                    info: window.session.info; live: client.liveMode
                }
                Item {
                    width: parent.width - 12; height: duelStage.sceneHeight * duelStage.sceneScale
                    anchors.centerIn: parent
                    FieldRow {
                        id: opponentHand; objectName: "opponentHandRow"
                        width: parent.width; height: duelStage.opponentHandSize * duelStage.sceneScale; z: 2
                        // 对齐逻辑平面 y=10 的场地外边缘，仅移动手牌，不改变场地布局。
                        y: (duelField.projectedHeight * 10 / 720 * duelField.depthScale(10) - 10) * duelStage.sceneScale
                        cards: window.scene.opponentHand || []
                        reverseCards: true
                        leftInset: fieldStatus.width + 12
                        movingInstances: duelAnimations.movingInstances
                        interaction: duelInteraction
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }
                    DuelField {
                        hintedZones: duelAnimations.hintedZones
                        id: duelField
                        objectName: "duelField"
                        width: parent.width; height: projectedHeight * duelStage.sceneScale
                        y: opponentHand.height - 10 * duelStage.sceneScale
                        scene: window.scene
                        interaction: duelInteraction
                        phase: window.session.info.phase || 0
                        live: client.liveMode
                        movingInstances: duelAnimations.movingInstances
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }
                    FieldRow {
                        id: ownHand
                        objectName: "ownHandRow"
                        width: parent.width; height: duelStage.ownHandSize * duelStage.sceneScale; z: 2
                        y: duelField.y + duelField.height - 35 * duelStage.sceneScale
                        cards: window.scene.ownHand || []
                        selectedInstances: client.selectedInstances
                        selectionActive: client.selecting
                        interaction: duelInteraction
                        movingInstances: duelAnimations.movingInstances
                        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                    }

                }
            }
            ColumnLayout {
                Layout.preferredWidth: window.sidePanelWidth
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 10
                ZonePanel {
                    objectName: "ownBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1
                    title: "我方除外"
                    cardHeight: window.sideCardHeight
                    cards: window.scene.ownBanished || []
                    movingInstances: duelAnimations.movingInstances
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
                ZonePanel {
                    objectName: "ownGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredHeight: 1.25
                    title: "我方墓地"
                    cardHeight: window.sideCardHeight
                    cards: window.scene.ownGrave || []
                    movingInstances: duelAnimations.movingInstances
                    interaction: duelInteraction
                    onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
                }
            }
        }

        Rectangle {
            objectName: "cardInformationPanel"
            Layout.fillWidth: true
            Layout.preferredHeight: window.informationHeight
            color: "#1a2533"
            radius: 10
            border.color: "#314054"
            RowLayout {
                anchors.fill: parent; anchors.margins: 8
                spacing: 12
                Rectangle {
                    objectName: "chatPanel"
                    Layout.preferredWidth: Math.max(300, Math.min(560, window.width * 0.30))
                    Layout.fillHeight: true
                    color: "#121c29"; radius: 8; border.color: "#263747"
                    ColumnLayout {
                        anchors.fill: parent; anchors.margins: 8; spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "聊天"; font.pixelSize: 14; font.weight: Font.DemiBold; color: "#e5ecf4" }
                            Item { Layout.fillWidth: true }
                            Button {
                                objectName: "sendTipButton"; text: "发送tip"; implicitWidth: 84; implicitHeight: 26
                                enabled: window.session.active && window.session.joined
                                onClicked: window.session.sendChat("/tip")
                            }
                        }
                        ListView {
                            id: chatMessages; objectName: "chatMessages"
                            Layout.fillWidth: true; Layout.fillHeight: true
                            clip: true; spacing: 6
                            model: window.session.chatMessages
                            ScrollBar.vertical: ScrollBar {}
                            onCountChanged: Qt.callLater(positionViewAtEnd)
                            delegate: Text {
                                required property string modelData
                                width: ListView.view.width
                                text: modelData; textFormat: Text.PlainText
                                wrapMode: Text.Wrap; color: "#c4d1df"; font.pixelSize: 12
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 6
                            TextField {
                                id: chatInput; objectName: "chatInput"
                                Layout.fillWidth: true; implicitHeight: 30; maximumLength: 255
                                placeholderText: window.session.joined ? "输入消息" : "加入房间后聊天"
                                enabled: window.session.active && window.session.joined
                                function sendMessage() { if(window.session.sendChat(text)) clear() }
                                onAccepted: sendMessage()
                            }
                            Button {
                                objectName: "sendChatButton"; text: "发送"; implicitWidth: 64; implicitHeight: 30
                                enabled: chatInput.enabled && chatInput.text.trim().length > 0
                                onClicked: chatInput.sendMessage()
                            }
                        }
                    }
                }
                Rectangle { Layout.fillHeight: true; width: 1; color: "#344458" }
                CardTile {
                    Layout.preferredHeight: Math.min(156, window.height * 0.19)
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
                            objectName: "cardEffectText"
                            readOnly: true
                            activeFocusOnPress: false
                            cursorVisible: false
                            cursorDelegate: Item {}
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
                    objectName: "duelInformationPanel"
                    Layout.preferredWidth: 310; Layout.minimumWidth: 310; Layout.maximumWidth: 310; Layout.fillHeight: true
                    spacing: 3
                    TimingControls { visible: client.liveMode; enabled: window.session.inDuel && !window.session.observer }
                    Label { visible: !client.liveMode; text: client.liveMode ? window.session.status : client.selecting ? "选择手牌  ·  " + client.selectedCount + " / 2" : "选卡交互"; color: "#71dfc7"; font.weight: Font.DemiBold }
                    Label {
                        Layout.fillWidth: true
                        text: client.liveMode ? (window.session.error || window.session.request.title || (window.session.info.waiting ? "等待对方"+"·".repeat(window.waitTick+1) : window.session.eventText) || "等待服务器消息") : client.feedback
                        maximumLineCount: 1; elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        color: "#b7c8d9"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true
                        visible: duelInteraction.utilityOptions.length > 0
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
                    }
                    RowLayout {
                        objectName: "cardResponseActions"
                        visible: client.liveMode && (duelInteraction.cardRequest || duelInteraction.placeRequest)
                        ActionButton {
                            text: "确认"; enabled: duelInteraction.canConfirm; onClicked: duelInteraction.confirm()
                            SelectionOutline {anchors.fill: parent;visible: duelInteraction.canConfirm;accent: "#ffe16d"}
                        }
                        ActionButton {
                            text: window.session.request.cancelLabel || "取消";visible: window.session.request.cancelable===true;onClicked: window.session.cancelRequest(window.session.request.serial)
                            SelectionOutline {anchors.fill: parent;visible: window.session.request.finishable===true;accent: "#ffe16d"}
                        }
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

    }

    DuelAnimations {
        id: duelAnimations; objectName: "duelAnimations"
        anchors.fill: parent; z: 50
        presentationCenter: duelField.presentationCenterFor(duelAnimations)
        locate: location => location.location === 2
            ? (location.player === 0 ? ownHand : opponentHand).pointFor(location.sequence, duelAnimations, location.count)
            : duelField.pointFor(location, duelAnimations)
        Connections {
            target: window.session
            function onAnimationRequested(event) { duelAnimations.play(event) }
            function onChanged() { if(!window.session.active) duelAnimations.clear() }
        }
    }
    ConnectionDialog { id: connectionDialog; anchors.centerIn: parent }
    DuelInteraction { id: duelInteraction; objectName: "duelInteraction"; anchors.fill: parent; z: 100 }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: duelInteraction.cancelOrFinish() }
    ResponseDialog {
        autoOpen: !duelInteraction.handlesRequest
        id: responseDialog; anchors.centerIn: parent
    }
    FolderDialog {
        id: folderDialog
        title: "选择 YGOPro 资源目录"
        onAccepted: client.loadData(selectedFolder)
    }
    AnimatedDialog {
        id: searchDialog
        objectName: "cardSearchDialog"
        closePolicy: Popup.CloseOnPressOutside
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
            spacing: 6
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
    AnimatedDialog {
        id: duelResult
        objectName: "duelResultDialog"
        closePolicy: Popup.CloseOnPressOutside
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
