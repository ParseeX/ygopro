import QtQuick
import "Theme.js" as Theme

// 原版选择候选的移动虚线；与可发动效果的扩散光波分开。
Canvas {
    id: outline
    property color accent: Theme.link
    property real lineWidth: 2.5
    property real phase: 0
    antialiasing: true
    NumberAnimation on phase {from: 0; to: 1; duration: 900; loops: Animation.Infinite; running: outline.visible}
    onPhaseChanged: requestPaint()
    onAccentChanged: requestPaint()
    onLineWidthChanged: requestPaint()
    onPaint: {
        const ctx=getContext("2d"), inset=lineWidth/2
        const w=width-lineWidth, h=height-lineWidth, length=2*(w+h)
        ctx.clearRect(0,0,width,height)
        if(w<=0 || h<=0) return
        function point(d) {
            d=((d%length)+length)%length
            if(d<w) return [inset+d,inset]
            d-=w;if(d<h)return[inset+w,inset+d]
            d-=h;if(d<w)return[inset+w-d,inset+h]
            return[inset,inset+h-(d-w)]
        }
        const step=Math.max(10,Math.min(width,height)*0.18)
        ctx.strokeStyle=accent;ctx.lineWidth=lineWidth
        for(let d=-step;d<length+step;d+=step) {
            ctx.beginPath()
            for(let j=0;j<=8;++j) {
                const p=point(d+phase*step+j*step*0.6/8)
                if(j===0)ctx.moveTo(p[0],p[1]);else ctx.lineTo(p[0],p[1])
            }
            ctx.strokeStyle=Theme.outlineShadow;ctx.lineWidth=lineWidth+1
            ctx.stroke()
            ctx.strokeStyle=accent;ctx.lineWidth=lineWidth
            ctx.stroke()
        }
    }
}
