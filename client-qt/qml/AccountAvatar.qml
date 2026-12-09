import QtQuick

Item {
    id: avatar
    property string accountName: ""
    property bool lookupEnabled: true
    property string endpoint: "https://api.moecube.com/accounts/users/"
    property url imageSource: ""
    property int generation: 0
    property var pendingRequest: null
    readonly property int status: picture.status
    function refresh() {
        const ticket = ++generation
        if(pendingRequest) pendingRequest.abort()
        pendingRequest = null
        imageSource = ""
        if(!lookupEnabled || !accountName.trim().length) return
        const request = new XMLHttpRequest()
        pendingRequest = request
        request.onreadystatechange = function() {
            if(request.readyState !== XMLHttpRequest.DONE || ticket !== generation) return
            pendingRequest = null
            timeout.stop()
            if(request.status !== 200) return
            const address = request.responseText.trim()
            // 账号接口返回图片 URL，不能把错误页或本地路径交给 Image。
            if(/^https:\/\/[^\s]+$/i.test(address)) imageSource = address
        }
        request.open("GET", endpoint + encodeURIComponent(accountName.trim()) + ".avatar")
        request.send()
        timeout.restart()
    }
    Timer {
        id: timeout; interval: 12000
        onTriggered: {
            ++avatar.generation
            if(avatar.pendingRequest) avatar.pendingRequest.abort()
            avatar.pendingRequest = null
        }
    }
    onAccountNameChanged: Qt.callLater(refresh)
    onLookupEnabledChanged: Qt.callLater(refresh)
    onEndpointChanged: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)
    Component.onDestruction: {
        ++generation
        if(pendingRequest) pendingRequest.abort()
    }
    Image {
        objectName: "avatarFallback"
        anchors.fill: parent; source: "art/default-avatar.jpg"
        fillMode: Image.PreserveAspectFit; visible: picture.status !== Image.Ready
    }
    Image {
        id: picture; anchors.fill: parent; source: avatar.imageSource
        asynchronous: true; cache: true
        fillMode: Image.PreserveAspectFit; visible: status === Image.Ready
    }
}
