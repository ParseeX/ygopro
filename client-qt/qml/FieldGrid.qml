import QtQuick

// 共用边合并后一次描边，避免各格子分别绘制边框造成接缝、双线和粗细变化。
Canvas {
    id: grid
    objectName: "fieldGrid"
    antialiasing: true
    smooth: true
    readonly property var geometry: buildGeometry()
    function buildGeometry() {
        const cells=[], edges={}
        function edge(axis, fixed, start, end) {
            const key=axis+":"+fixed
            if(!edges[key]) edges[key]=[]
            edges[key].push([start,end])
        }
        for(let row=0;row<5;++row) {
            for(let column=0;column<7;++column) {
                if(row===2 && column!==0 && column!==2 && column!==4 && column!==6) continue
                const x=52+128*column, y=40+128*row
                cells.push({x:x,y:y,side:column===0 || column===6})
                edge("h",y,x,x+128);edge("h",y+128,x,x+128)
                edge("v",x,y,y+128);edge("v",x+128,y,y+128)
            }
        }
        const segments=[]
        for(const key of Object.keys(edges)) {
            const spans=edges[key].sort((a,b)=>a[0]-b[0]), parts=key.split(":"), fixed=Number(parts[1])
            let start=spans[0][0], end=spans[0][1]
            function append() { segments.push(parts[0]==="h" ? [start,fixed,end,fixed] : [fixed,start,fixed,end]) }
            for(let i=1;i<spans.length;++i) {
                if(spans[i][0]<=end) end=Math.max(end,spans[i][1])
                else { append();start=spans[i][0];end=spans[i][1] }
            }
            append()
        }
        return {cells:cells,segments:segments}
    }
    onPaint: {
        const ctx=getContext("2d")
        ctx.clearRect(0,0,width,height)
        for(const cell of geometry.cells) {
            ctx.fillStyle=cell.side ? Qt.rgba(20/255,34/255,48/255,101/255) : Qt.rgba(26/255,43/255,58/255,50/255)
            ctx.fillRect(cell.x,cell.y,128,128)
        }
        ctx.beginPath()
        for(const line of geometry.segments) {
            ctx.moveTo(line[0],line[1]);ctx.lineTo(line[2],line[3])
        }
        ctx.strokeStyle="#677f92"
        ctx.lineWidth=1.5
        ctx.lineCap="butt"
        ctx.lineJoin="miter"
        ctx.stroke()
    }
}
