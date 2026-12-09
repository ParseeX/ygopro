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
    property bool avatarLookupEnabled: true
    Timer {interval: 500;repeat: true;running: window.session.inDuel && window.session.info.waiting===true;onTriggered: window.waitTick=(window.waitTick+1)%3}
    readonly property real informationHeight: 184 + Math.min(24, Math.max(0, (height - 760) * 0.04))
    // 五列卡图共用尺寸；高度上限为左侧八行卡片和操作区预留空间。
    readonly property real sideCardHeight: Math.max(36, Math.min(
        (Math.max(210, width * 276 / 1440) - 29) / 5 * 254 / 177,
        (duelBody.height - 306) / 8))
    readonly property real sidePanelWidth: Math.max(Math.max(210, width * 276 / 1440),
        5 * (Math.ceil(sideCardHeight * 177 / 254) + 3) + 14)

    component SideZone: ZonePanel {
        Layout.fillWidth: true
        Layout.preferredHeight: implicitHeight; Layout.minimumHeight: implicitHeight; Layout.maximumHeight: implicitHeight
        cardHeight: window.sideCardHeight; columns: 5
        movingInstances: duelAnimations.movingInstances
        interaction: duelInteraction
        onCardActivated: (instance, anchor) => { client.activateCard(instance); duelInteraction.activateCard(instance, anchor) }
    }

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

    component OperationButton: ActionButton { leftPadding: 8; rightPadding: 8 }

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
            ActionButton { objectName: "deckEditorButton"; text: window.session.siding ? "换备" : "卡组编辑"; enabled: !window.session.inDuel; onClicked: deckEditorDialog.open() }
            ActionButton { text: "保存录像"; enabled: window.session.replays.length>0; onClicked: replayDialog.open() }
            ActionButton { text: "播放录像"; enabled: !window.session.active && !client.engine.busy; onClicked: replayOpenFile.open() }
            ActionButton { objectName: "searchButton"; text: "查找卡片"; enabled: client.cardCount > 0; onClicked: searchDialog.open() }
            ActionButton { text: "资源目录"; enabled: !window.session.active && !client.engine.busy; onClicked: folderDialog.open() }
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
            id: duelBody
            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
            ColumnLayout {
                Layout.preferredWidth: window.sidePanelWidth
                Layout.minimumWidth: window.sidePanelWidth; Layout.maximumWidth: window.sidePanelWidth
                Layout.fillHeight: true; spacing: 6
                SideZone {
                    objectName: "opponentGravePanel"
                    title: "对方墓地"; visibleRows: 3
                    cards: window.scene.opponentGrave || []
                }
                SideZone {
                    objectName: "opponentBanishedPanel"
                    title: "对方除外"; visibleRows: 2
                    cards: window.scene.opponentBanished || []
                }
                SideZone {
                    objectName: "ownExtraPanel"
                    title: "我方额外"; visibleRows: 3
                    dimFaceDown: true
                    cards: window.scene.ownExtra || []
                }
                Rectangle {
                    objectName: "operationPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 160
                    color: "#1a2533"; radius: 8; border.color: "#314054"
                    ColumnLayout {
                        objectName: "duelInformationPanel"
                        anchors.fill: parent; anchors.margins: 8
                        spacing: 3
                        TimingControls { Layout.fillWidth: true; compact: true; visible: client.liveMode && !window.session.replayMode; enabled: window.session.inDuel && !window.session.observer }
                        ColumnLayout {
                            visible:window.session.replayMode;Layout.fillWidth:true;spacing:4
                            Label {text:"录像回放";color:"#71dfc7";font.bold:true}
                            RowLayout {
                                Layout.fillWidth:true;spacing:4
                                Button {objectName:"replayPlay";Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:32;font.pixelSize:12;text:window.session.replayPlaying?"暂停":"播放";onClicked:window.session.playReplay(!window.session.replayPlaying)}
                                Button {objectName:"replayPrevious";Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:32;font.pixelSize:12;text:"上一步";enabled:window.session.replayPosition>1;onClicked:window.session.seekReplay(window.session.replayPosition-1)}
                                Button {objectName:"replayNext";Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:32;font.pixelSize:12;text:"下一步";enabled:window.session.replayPosition<window.session.replayLength;onClicked:{window.session.playReplay(false);window.session.stepReplay()}}
                            }
                            Slider {Layout.fillWidth:true;Layout.preferredHeight:22;from:1;to:Math.max(1,window.session.replayLength);stepSize:1;value:window.session.replayPosition;onMoved:window.session.seekReplay(Math.round(value))}
                            RowLayout {
                                Layout.fillWidth:true;spacing:4
                                ComboBox {Layout.preferredWidth:66;Layout.preferredHeight:32;font.pixelSize:12;model:["0.5×","1×","2×","4×"];currentIndex:1;onActivated:window.session.replaySpeed=[0.5,1,2,4][currentIndex]}
                                Button {objectName:"replaySwap";Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:32;font.pixelSize:12;text:"切换视角";onClicked:window.session.swapReplayView()}
                                Button {objectName:"replayExit";Layout.fillWidth:true;Layout.preferredWidth:1;Layout.minimumWidth:0;Layout.preferredHeight:32;font.pixelSize:12;text:"退出录像";onClicked:window.session.leave()}
                            }
                        }
                        Label {visible:client.engine.busy || !!client.engine.error;Layout.fillWidth:true;wrapMode:Text.Wrap;text:client.engine.error || client.engine.status;color:client.engine.error?"#ffbba5":"#83d8c1"}
                        Button {visible:client.engine.busy;text:"取消加载";onClicked:client.engine.cancel()}
                        Label { visible: !client.liveMode; text: client.liveMode ? window.session.status : client.selecting ? "选择手牌  ·  " + client.selectedCount + " / 2" : "选卡交互"; color: "#71dfc7"; font.weight: Font.DemiBold }
                        Label {
                            Layout.fillWidth: true
                            text: window.session.replayMode ? (window.session.error || "第 "+window.session.replayPosition+" / "+window.session.replayLength+" 步") : client.liveMode ? (window.session.error || window.session.request.title || (window.session.info.waiting ? "等待对方"+"·".repeat(window.waitTick+1) : window.session.eventText) || "等待服务器消息") : client.feedback
                            maximumLineCount: 1; elide: Text.ElideRight
                            wrapMode: Text.Wrap
                            color: "#b7c8d9"
                            font.pixelSize: 12
                        }
                        Item { Layout.fillHeight: true }
                        Flow {
                            Layout.fillWidth: true; spacing: 4
                            visible: duelInteraction.utilityOptions.length > 0
                            Repeater {
                                model: duelInteraction.utilityOptions
                                delegate: OperationButton {
                                    required property var modelData
                                    objectName: "utilityAction-" + modelData.index
                                    text: modelData.label
                                    onClicked: duelInteraction.send(modelData.index, window.session.request.serial)
                                }
                            }
                        }
                        Flow {
                            Layout.fillWidth: true; spacing: 4
                            objectName: "cardResponseActions"
                            visible: client.liveMode && (duelInteraction.cardRequest || duelInteraction.placeRequest)
                            OperationButton {
                                text: "确认"; enabled: duelInteraction.canConfirm; onClicked: duelInteraction.confirm()
                                SelectionOutline {anchors.fill: parent;visible: duelInteraction.canConfirm;accent: "#ffe16d"}
                            }
                            OperationButton {
                                text: window.session.request.cancelLabel || "取消";visible: window.session.request.cancelable===true;onClicked: window.session.cancelRequest(window.session.request.serial)
                                SelectionOutline {anchors.fill: parent;visible: window.session.request.finishable===true;accent: "#ffe16d"}
                            }
                            OperationButton { text: "卡图选卡"; visible: duelInteraction.cardRequest; onClicked: duelInteraction.showChoices() }
                        }
                        Flow {
                            Layout.fillWidth: true; spacing: 4
                            visible: client.liveMode && duelInteraction.chainChoosing
                            OperationButton { text: "返回询问"; visible: !!duelInteraction.declineOption; onClicked: duelInteraction.askChain() }
                            OperationButton { text: "卡图选卡"; visible: duelInteraction.chainOptions.some(o => !duelInteraction.onBoard(o)); onClicked: duelInteraction.showChoices() }
                        }
                        OperationButton { visible: client.liveMode && window.session.request.serial !== undefined && !duelInteraction.handlesRequest; text: "处理当前操作"; primary: true; onClicked: responseDialog.open() }
                        OperationButton {
                            objectName: "surrenderButton"; text: "投降"
                            visible: window.session.inDuel && !window.session.observer && !window.session.info.finished
                            onClicked: surrenderDialog.open()
                        }
                        Flow {
                            Layout.fillWidth: true; spacing: 4
                            visible: !client.liveMode
                            OperationButton {
                                objectName: "beginSelectionButton"
                                visible: !client.selecting
                                text: "体验选卡"; primary: true
                                enabled: client.cardCount > 0
                                onClicked: client.beginSelection()
                            }
                            OperationButton {
                                objectName: "confirmSelectionButton"
                                visible: client.selecting
                                text: "确认选择"; primary: true
                                enabled: client.canConfirm
                                onClicked: client.confirmSelection()
                            }
                            OperationButton {
                                visible: client.selecting
                                text: "取消"
                                onClicked: client.cancelSelection()
                            }
                        }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                Rectangle {
                    id: duelStage
                    objectName: "duelStage"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 700
                    Layout.fillHeight: true
                    // 同一物理尺寸；立起的对手手牌按其落脚边缘的深度投影，不能用怪兽区深度。
                    readonly property real ownHandSize: 116 * duelField.depthScale(710)
                    readonly property real opponentHandSize: 116 * duelField.depthScale(10)
                    readonly property real sceneHeight: duelField.projectedHeight + ownHandSize + opponentHandSize - 45
                    readonly property real handTopSpace: Math.max(24, Math.min(48, height * 0.055))
                    // 固定原先 28°、深度系数 0.07 的缩放预算；改倾角或透视均不触发补偿放大。
                    readonly property real scaleHeight: Math.max(sceneHeight,
                        720 * Math.cos(28 * Math.PI / 180) / 1.07 + 116
                        + 116 / (1 + 2 * 0.07 / 0.93 * (1 - 10 / 720)) - 45)
                    readonly property real sceneScale: Math.min((width - 12) / 1000, (height - 12 - handTopSpace) / scaleHeight)
                    // 以低对比的石墨色托住卡图，避免风景图片干扰场面阅读。
                    color: "#181d23"
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#20262d" }
                        GradientStop { position: 0.55; color: "#181d23" }
                        GradientStop { position: 1; color: "#11161c" }
                    }
                    radius: 8
                    border.color: "#2e4153"
                    clip: true
                    DuelStatusPanel {
                        id: fieldStatus; objectName: "fieldStatusPanel"
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.topMargin: 8; z: 5
                        info: window.session.info; live: client.liveMode
                        ownHandCount: (window.scene.ownHand || []).length
                        opponentHandCount: (window.scene.opponentHand || []).length
                        avatarLookupEnabled: window.avatarLookupEnabled
                    }
                    Item {
                        width: parent.width - 12; height: duelStage.sceneHeight * duelStage.sceneScale
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: duelStage.handTopSpace / 2
                        FieldRow {
                            id: opponentHand; objectName: "opponentHandRow"
                            width: parent.width; height: duelStage.opponentHandSize * duelStage.sceneScale; z: 2
                            // 对齐逻辑平面 y=10 的场地外边缘，仅移动手牌，不改变场地布局。
                            y: (duelField.projectedHeight * 10 / 720 * duelField.depthScale(10) - 10) * duelStage.sceneScale
                            cards: window.scene.opponentHand || []
                            reverseCards: true
                            leftInset: fieldStatus.playerWidth + 18
                            rightInset: fieldStatus.playerWidth + 18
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
                            turn: window.session.info.turn || 0
                            gameNumber: window.session.info.gameNumber || 1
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
                Rectangle {
                    objectName: "cardInformationPanel"
                    Layout.fillWidth: true
                    Layout.preferredHeight: window.informationHeight
                    Layout.minimumHeight: window.informationHeight; Layout.maximumHeight: window.informationHeight
                    color: "#1a2533"; radius: 8; border.color: "#314054"
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 8; spacing: 12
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
                    }
                }
            }
            ColumnLayout {
                Layout.preferredWidth: window.sidePanelWidth
                Layout.minimumWidth: window.sidePanelWidth; Layout.maximumWidth: window.sidePanelWidth
                Layout.fillHeight: true; spacing: 6
                SideZone {
                    objectName: "opponentExtraPanel"
                    title: "对方额外（表侧）"; visibleRows: 1
                    cards: (window.scene.opponentExtra || []).filter(c => c.faceDown === false && c.known === true && c.code > 0)
                }
                SideZone {
                    objectName: "ownBanishedPanel"
                    title: "我方除外"; visibleRows: 2
                    cards: window.scene.ownBanished || []
                }
                SideZone {
                    objectName: "ownGravePanel"
                    title: "我方墓地"; visibleRows: 3
                    cards: window.scene.ownGrave || []
                }
                Rectangle {
                    objectName: "chatPanel"
                    Layout.fillWidth: true; Layout.minimumHeight: 130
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
            function onReplayReset() {duelAnimations.clear()}
        }
    }
    ConnectionDialog { id: connectionDialog; anchors.centerIn: parent; onEditDeckRequested: {connectionDialog.close();deckEditorDialog.open()} }
    FileDialog {id:replayOpenFile;title:"播放录像";nameFilters:["YGOPro 录像 (*.yrp)"];onAccepted:client.engine.openReplay(selectedFile)}
    DeckEditorDialog {id:deckEditorDialog;anchors.centerIn:parent}
    AnimatedDialog {
        id:replayDialog;anchors.centerIn:parent;title:"保存录像";width:570;height:400;modal:true
        property int selectedReplay:-1
        ColumnLayout {
            anchors.fill:parent
            Label {text:"收到的各局录像会保留在此列表，关闭程序前可分别保存。";Layout.fillWidth:true;wrapMode:Text.Wrap}
            ListView {
                Layout.fillWidth:true;Layout.fillHeight:true;clip:true;model:window.session.replays
                delegate:ItemDelegate {
                    required property var modelData
                    width:ListView.view.width;text:modelData.title
                    onClicked:{replayDialog.selectedReplay=modelData.index;replaySaveFile.open()}
                }
            }
            Label {text:window.session.error;visible:!!text;Layout.fillWidth:true;wrapMode:Text.Wrap;color:"#ffbba5"}
            Button {text:"关闭";onClicked:replayDialog.close()}
        }
    }
    FileDialog {
        id:replaySaveFile;title:"保存本局录像";fileMode:FileDialog.SaveFile;defaultSuffix:"yrp";nameFilters:["YGOPro 录像 (*.yrp)"]
        onAccepted:window.session.saveReplay(replayDialog.selectedReplay,selectedFile)
    }
    AnimatedDialog {
        id: surrenderDialog; anchors.centerIn: parent; width: 320; title: "确认投降？"
        modal: true; closePolicy: Popup.NoAutoClose; rightClickEnabled: true; onRightClicked: close()
        ColumnLayout {
            width: parent.width
            Label { text: "投降将结束本局对战。"; color: "#e5edf5" }
            RowLayout {
                Button { text: "继续对战"; onClicked: surrenderDialog.close() }
                Button { text: "投降"; onClicked: { window.session.surrender(); surrenderDialog.close() } }
            }
        }
    }
    DuelInteraction { id: duelInteraction; objectName: "duelInteraction"; anchors.fill: parent; z: 100 }
    MouseArea { anchors.fill: parent; z: 101; acceptedButtons: Qt.RightButton; onClicked: duelInteraction.cancelOrFinish() }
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
        Label { text: window.session.info.match ? "本局决斗已结束。比分 "+window.session.info.ownWins+" : "+window.session.info.opponentWins : "本局决斗已结束。" }
        footer: DialogButtonBox {
            ActionButton { text: "确定"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
            onAccepted: duelResult.close()
        }
        Connections {
            target: window.session
            function onChanged() {
                if(window.session.info.finished && !window.session.replayMode && !duelResult.shown) { duelResult.shown = true; duelResult.open() }
                else if(!window.session.info.finished) { duelResult.shown = false; duelResult.close() }
            }
        }
        property bool shown: false
    }
    }
}
