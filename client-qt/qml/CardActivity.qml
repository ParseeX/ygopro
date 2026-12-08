import QtQuick

Item {
    id: activity
    property bool effectActive: false
    readonly property color accent: effectActive ? "#70e5ef" : "#f2cb69"
    property real progress: 0
    property real breath: 0.25
    NumberAnimation on progress { from: 0; to: 1; duration: 1900; loops: Animation.Infinite; running: activity.visible }
    SequentialAnimation on breath {
        running: activity.visible && activity.effectActive; loops: Animation.Infinite
        NumberAnimation { to: 0.65; duration: 850; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.25; duration: 850; easing.type: Easing.InOutSine }
    }
    Rectangle {
        anchors.fill: parent; color: "transparent"; radius: 2
        border.color: activity.accent; border.width: 5
        opacity: activity.effectActive ? 0.10 + activity.breath * 0.15 : 0.10
    }
    Rectangle {
        anchors.fill: parent; anchors.margins: 1; color: "transparent"; radius: 1
        border.color: activity.accent; border.width: 1; opacity: 0.6
    }
    Canvas {
        id: trail
        anchors.fill: parent; antialiasing: true
        Connections {
            target: activity
            function onProgressChanged() { trail.requestPaint() }
            function onAccentChanged() { trail.requestPaint() }
        }
        onPaint: {
            const ctx=getContext("2d"), w=width-3, h=height-3, perimeter=2*(w+h)
            ctx.clearRect(0,0,width,height)
            if(w<=0 || h<=0) return
            function point(distance) {
                let d=((distance%perimeter)+perimeter)%perimeter
                if(d<w) return [1.5+d,1.5]
                d-=w
                if(d<h) return [1.5+w,1.5+d]
                d-=h
                if(d<w) return [1.5+w-d,1.5+h]
                return [1.5,1.5+h-(d-w)]
            }
            ctx.lineWidth=2;ctx.lineCap="round"
            for(let i=0;i<28;++i) {
                const a=point((activity.progress-0.20+i/28*0.20)*perimeter)
                const b=point((activity.progress-0.20+(i+1)/28*0.20)*perimeter)
                ctx.strokeStyle=Qt.rgba(activity.accent.r,activity.accent.g,activity.accent.b,0.15+0.85*i/27)
                ctx.beginPath();ctx.moveTo(a[0],a[1]);ctx.lineTo(b[0],b[1]);ctx.stroke()
            }
        }
    }
}
