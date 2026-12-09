import QtQuick

Item {
    id: avatar
    property string accountName: ""
    property bool lookupEnabled: true
    property string endpoint: "https://api.moecube.com/accounts/users/"
    property url imageSource: ""
    property int generation: 0
    property var pendingRequest: null
    property int attempts: 0
    property int retryDelay: 1000
    readonly property int status: picture.status
    function refresh() {
        ++generation
        timeout.stop()
        retry.stop()
        if(pendingRequest) pendingRequest.abort()
        pendingRequest = null
        attempts = 0
        imageSource = ""
        lookup()
    }
    function retryLater() {
        if(lookupEnabled && accountName.trim().length && attempts < 3 && !retry.running) {
            retry.interval = retryDelay * Math.max(1, attempts)
            retry.start()
        }
    }
    function lookup() {
        if(!lookupEnabled || !accountName.trim().length) return
        const ticket = ++generation
        ++attempts
        if(picture.status === Image.Error) imageSource = ""
        const request = new XMLHttpRequest()
        pendingRequest = request
        request.onreadystatechange = function() {
            if(request.readyState !== XMLHttpRequest.DONE || ticket !== generation) return
            pendingRequest = null
            timeout.stop()
            if(request.status !== 200) {
                // 只重试网络中断、限流和服务临时故障，404 等确定失败不重复请求。
                if(request.status === 0 || request.status === 408 || request.status === 429 || request.status >= 500) retryLater()
                return
            }
            const address = request.responseText.trim()
            // 账号接口返回图片 URL，不能把错误页或本地路径交给 Image。
            if(/^https:\/\/[^\s]+$/i.test(address)) imageSource = address
        }
        request.open("GET", endpoint + encodeURIComponent(accountName.trim()) + ".avatar")
        request.send()
        timeout.restart()
    }
    Timer { id: retry; onTriggered: avatar.lookup() }
    Timer {
        id: timeout; interval: 12000
        onTriggered: {
            ++avatar.generation
            if(avatar.pendingRequest) avatar.pendingRequest.abort()
            avatar.pendingRequest = null
            avatar.retryLater()
        }
    }
    onAccountNameChanged: Qt.callLater(refresh)
    onLookupEnabledChanged: Qt.callLater(refresh)
    onEndpointChanged: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)
    Component.onDestruction: {
        ++generation
        timeout.stop()
        retry.stop()
        if(pendingRequest) pendingRequest.abort()
    }
    Image {
        objectName: "avatarFallback"
        anchors.fill: parent; source: "art/default-avatar.jpg"
        fillMode: Image.PreserveAspectFit; visible: picture.status !== Image.Ready
    }
    Image {
        id: picture; anchors.fill: parent; source: avatar.imageSource
        asynchronous: true; cache: false
        fillMode: Image.PreserveAspectFit; visible: status === Image.Ready
        onStatusChanged: {
            if(status === Image.Error) avatar.retryLater()
            else if(status === Image.Ready) retry.stop()
        }
    }
}
