import QtQuick

Item {
    id: rating
    property string accountName: ""
    property bool lookupEnabled: true
    property string endpoint: "https://sapi.moecube.com:444/ygopro/arena/user?username="
    property real points: -1
    property int rank: -1
    property real winRate: -1
    readonly property bool available: points >= 0
    property int generation: 0
    property var pendingRequest: null
    visible: false
    function refresh() {
        const ticket = ++generation
        timeout.stop()
        if(pendingRequest) pendingRequest.abort()
        pendingRequest = null
        points = -1
        rank = -1
        winRate = -1
        if(!lookupEnabled || !accountName.trim().length) return
        const request = new XMLHttpRequest()
        pendingRequest = request
        request.onreadystatechange = function() {
            if(request.readyState !== XMLHttpRequest.DONE || ticket !== generation) return
            timeout.stop()
            pendingRequest = null
            if(request.status !== 200) return
            try {
                const data = JSON.parse(request.responseText)
                // 不存在的账号也返回默认 1000 PT；必须有有效竞技记录才能展示。
                if(data && typeof data.pt === "number" && isFinite(data.pt) && data.pt >= 0
                        && typeof data.arena_rank === "number" && data.arena_rank > 0) {
                    points = data.pt
                    rank = data.arena_rank
                    const counts=[data.athletic_win,data.athletic_lose,data.athletic_draw]
                    if(counts.every(n=>typeof n==="number" && isFinite(n) && n>=0)) {
                        const total=counts[0]+counts[1]+counts[2]
                        if(total>0)winRate=100*counts[0]/total
                    }
                }
            } catch(error) { /* 查询失败时保持隐藏，不打断对局。 */ }
        }
        request.open("GET", endpoint + encodeURIComponent(accountName.trim()))
        request.send()
        timeout.restart()
    }
    Timer {
        id: timeout; interval: 10000
        onTriggered: {
            ++rating.generation
            if(rating.pendingRequest) rating.pendingRequest.abort()
            rating.pendingRequest = null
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
}
