import QtQuick
import QtQuick.Controls

Dialog {
    id: dialog
    property bool rightClickEnabled: false
    signal rightClicked()
    // 覆盖完整弹框，包括标题和内边距；只接收右键，左键仍交给原控件。
    MouseArea {
        parent: dialog.contentItem ? dialog.contentItem.parent : null
        anchors.fill: parent; z: 10000
        enabled: dialog.visible && dialog.rightClickEnabled
        acceptedButtons: Qt.RightButton
        onClicked: dialog.rightClicked()
    }
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 }
            NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: 140; easing.type: Easing.OutCubic }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { property: "opacity"; to: 0; duration: 90 }
            NumberAnimation { property: "scale"; to: 0.98; duration: 90 }
        }
    }
}
