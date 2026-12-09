import QtQuick

// 统一使用 24 单位画布，缩放时保持图标线条和轮廓一致。
Canvas {
    id: icon
    property string kind: "available"
    property color ink: "white"
    antialiasing: true
    onKindChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx=getContext("2d")
        ctx.reset();ctx.clearRect(0,0,width,height);ctx.scale(width/24,height/24)
        ctx.strokeStyle=ink;ctx.fillStyle=ink;ctx.lineWidth=1.7
        ctx.lineCap="round";ctx.lineJoin="round"
        if(kind==="undo") {
            ctx.beginPath();ctx.moveTo(9,4);ctx.lineTo(4,9);ctx.lineTo(9,14)
            ctx.moveTo(4,9);ctx.lineTo(14,9);ctx.bezierCurveTo(22,9,22,20,14,20);ctx.lineTo(10,20);ctx.stroke()
        } else if(kind==="replay-save") {
            ctx.strokeRect(3,3,18,16)
            for(let x=6;x<=18;x+=6){ctx.beginPath();ctx.moveTo(x,3);ctx.lineTo(x,6);ctx.stroke()}
            ctx.beginPath();ctx.moveTo(12,9);ctx.lineTo(12,16);ctx.moveTo(8,12);ctx.lineTo(12,16);ctx.lineTo(16,12);ctx.stroke()
        } else if(kind==="exit-practice") {
            ctx.beginPath();ctx.moveTo(10,3);ctx.lineTo(4,3);ctx.lineTo(4,21);ctx.lineTo(10,21)
            ctx.moveTo(10,12);ctx.lineTo(21,12);ctx.moveTo(16,7);ctx.lineTo(21,12);ctx.lineTo(16,17);ctx.stroke()
        } else if(kind==="surrender") {
            ctx.beginPath();ctx.moveTo(6,21);ctx.lineTo(6,3);ctx.stroke()
            ctx.beginPath();ctx.moveTo(6,4);ctx.bezierCurveTo(11,1,14,7,20,4)
            ctx.lineTo(20,14);ctx.bezierCurveTo(14,17,11,11,6,14);ctx.closePath();ctx.fill()
        } else if(kind==="available") {
            ctx.beginPath();ctx.moveTo(14,3);ctx.lineTo(5,14);ctx.lineTo(11,14)
            ctx.lineTo(10,21);ctx.lineTo(19,10);ctx.lineTo(13,10);ctx.closePath();ctx.fill()
        } else {
            ctx.beginPath();ctx.moveTo(6,16);ctx.lineTo(7.5,13);ctx.lineTo(7.5,10)
            ctx.bezierCurveTo(7.5,4,16.5,4,16.5,10);ctx.lineTo(16.5,13);ctx.lineTo(18,16)
            ctx.closePath();ctx.stroke()
            ctx.beginPath();ctx.arc(12,17,2,0,Math.PI);ctx.stroke()
            ctx.beginPath();ctx.moveTo(12,3.5);ctx.lineTo(12,5.5);ctx.stroke()
            if(kind==="ignore") {
                ctx.beginPath();ctx.moveTo(3,3);ctx.lineTo(21,21);ctx.stroke()
            } else {
                ctx.beginPath();ctx.moveTo(4,6);ctx.quadraticCurveTo(1,10,4,13)
                ctx.moveTo(20,6);ctx.quadraticCurveTo(23,10,20,13);ctx.stroke()
            }
        }
    }
}
