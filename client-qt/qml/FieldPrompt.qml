import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme

// 只承载当前任务，不接管场地点击；演出结束后稍等片刻再恢复。
Label {
    id: prompt
    property bool attention: true
    property bool suppressed: false
    property real maximumWidth: 360
    property real uiScale: 1
    readonly property bool wanted: text.length > 0 && !suppressed
    property bool ready: false
    function refresh() {
        ready = false
        settle.stop()
        if(wanted) settle.start()
    }
    onWantedChanged: refresh()
    onTextChanged: refresh()
    Component.onCompleted: refresh()
    Timer { id: settle; interval: 150; onTriggered: prompt.ready = prompt.wanted }
    visible: ready && wanted
    width: maximumWidth
    height: 24 * uiScale
    padding: 0
    font.pixelSize: 13 * uiScale
    font.weight: Font.Normal
    fontSizeMode: Text.HorizontalFit
    minimumPixelSize: 1
    color: attention ? Theme.text : Theme.secondary
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.NoWrap
    maximumLineCount: 1
    elide: Text.ElideNone
    background: null
    Accessible.role: Accessible.StaticText
    Accessible.name: text
}
