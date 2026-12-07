import QtQuick
import QtQuick.Controls

Row {
    id: controls
    property var session: client.session
    property int heldKey: 0
    spacing: 5
    function modeForKey(key) { return key === Qt.Key_A ? 2 : key === Qt.Key_S ? 1 : key === Qt.Key_D ? 3 : 0 }
    function releaseKeys() { if(heldKey) { heldKey = 0; session.chainMode = 0 } }
    Keys.onPressed: event => {
        const mode = modeForKey(event.key)
        if(!enabled || !mode) return
        if(!event.isAutoRepeat) { heldKey = event.key; session.chainMode = mode }
        event.accepted = true
    }
    Keys.onReleased: event => {
        if(!modeForKey(event.key)) return
        if(!event.isAutoRepeat && event.key === heldKey) releaseKeys()
        event.accepted = true
    }
    onEnabledChanged: if(!enabled) releaseKeys()
    Repeater {
        model: [{mode: 1, label: "忽略时点", key: "S"}, {mode: 2, label: "显示时点", key: "A"}, {mode: 3, label: "可用时点", key: "D"}]
        delegate: Button {
            required property var modelData
            objectName: "timingMode-" + modelData.mode
            text: modelData.label
            implicitHeight: 30
            highlighted: controls.session.chainMode === modelData.mode
            onClicked: controls.session.chainMode = controls.session.chainMode === modelData.mode ? 0 : modelData.mode
            ToolTip.visible: hovered; ToolTip.text: "再点一次恢复默认判断；按住 " + modelData.key + " 临时生效"
        }
    }
}
