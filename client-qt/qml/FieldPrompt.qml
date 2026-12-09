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
    width: Math.min(maximumWidth, implicitWidth)
    height: 36 * uiScale
    leftPadding: 34 * uiScale
    rightPadding: 20 * uiScale
    font.pixelSize: 16 * uiScale
    font.weight: attention ? Font.DemiBold : Font.Normal
    color: attention ? Theme.text : Theme.secondary
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.NoWrap
    maximumLineCount: 1
    elide: Text.ElideRight
    background: Rectangle {
        radius: height / 2
        color: Theme.hud
        opacity: prompt.attention ? 0.9 : 0.65
        Rectangle {
            x: 16 * prompt.uiScale
            anchors.verticalCenter: parent.verticalCenter
            width: 5 * prompt.uiScale; height: width; radius: width / 2
            color: prompt.attention ? Theme.own : Theme.muted
        }
    }
    Accessible.role: Accessible.StaticText
    Accessible.name: text
}
