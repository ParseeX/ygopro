import QtQuick

Item {
    id: activity
    property bool effectActive: false
    readonly property color accent: effectActive ? "#70e5ef" : "#f2cb69"
    property real progress: 0
    property real breath: 0.25
    NumberAnimation on progress { from: 0; to: 1; duration: 1900; loops: Animation.Infinite; running: activity.visible && activity.effectActive }
    SequentialAnimation on breath {
        running: activity.visible && !activity.effectActive; loops: Animation.Infinite
        NumberAnimation { to: 0.65; duration: 850; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.25; duration: 850; easing.type: Easing.InOutSine }
    }
    Rectangle {
        visible: activity.effectActive
        anchors.fill: parent; color: "transparent"; radius: 2
        border.color: activity.accent; border.width: 7
        opacity: 0.16
    }
    Rectangle {
        visible: activity.effectActive
        anchors.fill: parent; anchors.margins: 1; color: "transparent"; radius: 1
        border.color: activity.accent; border.width: 2; opacity: 0.7
    }
    Canvas {
        id: trail
        anchors.fill: parent; antialiasing: true
        opacity: activity.effectActive ? 1 : 0.45 + activity.breath * 0.7
        Connections {
            target: activity
            function onProgressChanged() { trail.requestPaint() }
            function onAccentChanged() { trail.requestPaint() }
        }
        onPaint: {
            const ctx=getContext("2d"), w=width-4, h=height-4, perimeter=2*(w+h)
            ctx.clearRect(0,0,width,height)
            if(w<=0 || h<=0) return
            if(!activity.effectActive) {
                const length=Math.min(18,Math.min(w,h)*0.24)
                ctx.strokeStyle=activity.accent;ctx.lineWidth=3.5;ctx.lineCap="round";ctx.lineJoin="round"
                for(const corner of [[2,2,1,1],[2+w,2,-1,1],[2+w,2+h,-1,-1],[2,2+h,1,-1]]) {
                    ctx.beginPath();ctx.moveTo(corner[0]+corner[2]*length,corner[1])
                    ctx.lineTo(corner[0],corner[1]);ctx.lineTo(corner[0],corner[1]+corner[3]*length);ctx.stroke()
                }
                return
            }
            function point(distance) {
                let d=((distance%perimeter)+perimeter)%perimeter
                if(d<w) return [2+d,2]
                d-=w
                if(d<h) return [2+w,2+d]
                d-=h
                if(d<w) return [2+w-d,2+h]
                return [2,2+h-(d-w)]
            }
            ctx.lineWidth=3.5;ctx.lineCap="round"
            for(let i=0;i<28;++i) {
                const a=point((activity.progress-0.20+i/28*0.20)*perimeter)
                const b=point((activity.progress-0.20+(i+1)/28*0.20)*perimeter)
                ctx.strokeStyle=Qt.rgba(activity.accent.r,activity.accent.g,activity.accent.b,0.15+0.85*i/27)
                ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(b[0],b[1]);ctx.stroke()
            }
        }
    }
}
