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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Label { text: "YGOPro"; font.pixelSize: 24; font.weight: Font.DemiBold; color: "#edf5fc" }
            Rectangle { width: 1; height: 20; color: "#354254" }
            Label { text: "对战界面 · 交互预览"; color: "#a2b4c8" }
            Item { Layout.fillWidth: true }
            Label { text: "●  未连接服务器"; color: "#9aafc5"; font.pixelSize: 12 }
            ActionButton { objectName: "searchButton"; text: "查找卡片"; enabled: client.cardCount > 0; onClicked: searchDialog.open() }
            ActionButton { text: "资源目录"; onClicked: folderDialog.open() }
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
                Layout.preferredWidth: Math.max(170, window.width * 0.145)
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 12
                ZonePanel {
                    objectName: "opponentGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "对方墓地"; subtitle: "公开区域"
                    cards: window.scene.opponentGrave || []
                    onCardActivated: instance => client.activateCard(instance)
                }
                ZonePanel {
                    objectName: "opponentBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "对方除外"; subtitle: "里侧卡片保留背面"
                    cards: window.scene.opponentBanished || []
                    onCardActivated: instance => client.activateCard(instance)
                }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 700
                Layout.fillHeight: true
                color: "#131d29"
                radius: 12
                border.color: "#293a4c"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 7
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "对方"; color: "#bed0e0"; font.weight: Font.DemiBold }
                        Label { text: "LP —"; color: "#9aadc2"; font.pixelSize: 18 }
                        Item { Layout.fillWidth: true }
                        Label { text: "本地示例场面"; color: "#6e879c"; font.pixelSize: 11 }
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.preferredHeight: 48
                        label: "手牌"; cards: window.scene.opponentHand || []
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        label: "魔陷"; cards: window.scene.opponentSpells || []
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        label: "怪兽"; cards: window.scene.opponentMonsters || []
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        label: "额外\n怪兽"; cards: window.scene.extraMonsters || []
                        alignExtraZones: true
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        label: "怪兽"; cards: window.scene.ownMonsters || []
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    FieldRow {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        label: "魔陷"; cards: window.scene.ownSpells || []
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: "#293849" }
                    FieldRow {
                        objectName: "ownHandRow"
                        Layout.fillWidth: true; Layout.preferredHeight: Math.min(90, window.height * 0.095)
                        label: "手牌"; cards: window.scene.ownHand || []
                        selectedInstances: client.selectedInstances
                        selectionActive: client.selecting
                        onCardActivated: instance => client.activateCard(instance)
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "我方"; color: "#bed0e0"; font.weight: Font.DemiBold }
                        Label { text: "LP —"; color: "#9aadc2"; font.pixelSize: 18 }
                        Item { Layout.fillWidth: true }
                        Label { text: "点击卡片查看详情"; color: "#91a9bc"; font.pixelSize: 11 }
                    }
                }
            }
            ColumnLayout {
                Layout.preferredWidth: Math.max(170, window.width * 0.145)
                Layout.minimumWidth: Layout.preferredWidth
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 12
                ZonePanel {
                    objectName: "ownBanishedPanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "我方除外"; subtitle: "除外区域"
                    cards: window.scene.ownBanished || []
                    onCardActivated: instance => client.activateCard(instance)
                }
                ZonePanel {
                    objectName: "ownGravePanel"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    title: "我方墓地"; subtitle: "公开区域"
                    cards: window.scene.ownGrave || []
                    onCardActivated: instance => client.activateCard(instance)
                }
            }
        }

        Rectangle {
            objectName: "cardInformationPanel"
            Layout.fillWidth: true
            Layout.preferredHeight: 206
            color: "#1a2533"
            radius: 10
            border.color: "#314054"
            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 18
                CardTile {
                    Layout.preferredWidth: 106; Layout.preferredHeight: 150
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
                    Label { text: client.selecting ? "选择手牌  ·  " + client.selectedCount + " / 2" : "选卡交互"; color: "#71dfc7"; font.weight: Font.DemiBold }
                    Label {
                        Layout.fillWidth: true
                        text: client.feedback
                        wrapMode: Text.Wrap
                        color: "#b7c8d9"
                        font.pixelSize: 12
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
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
            Label { text: "开发版  ·  场面为示例，尚未接入对战"; color: "#8195ab"; font.pixelSize: 11 }
            Item { Layout.fillWidth: true }
            Label { text: "本地卡库 " + client.cardCount + " 张  ·  缺失卡图以文字显示"; color: "#8195ab"; font.pixelSize: 11 }
        }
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
}
