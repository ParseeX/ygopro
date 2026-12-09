import "Theme.js" as Theme
import QtQuick

// 保留原格子坐标，绘制带间隔的面板与阵营角标；共边数据供几何校验使用。
Canvas {
    id: grid
    objectName: "fieldGrid"
    property real cellOpacity: 1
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
    onCellOpacityChanged: requestPaint()
    onPaint: {
        const ctx=getContext("2d")
        ctx.clearRect(0,0,width,height)
        for(const cell of geometry.cells) {
            const x=cell.x+3,y=cell.y+3,w=122,h=122;
            ctx.globalAlpha=grid.cellOpacity
            ctx.fillStyle=cell.side?Theme.fieldSide:Theme.fieldCell;ctx.fillRect(x,y,w,h);
            ctx.globalAlpha=1
            ctx.strokeStyle=Theme.fieldLine;ctx.lineWidth=1;ctx.strokeRect(x,y,w,h);
            ctx.strokeStyle=cell.y<296?Theme.fieldOpponentCorner:Theme.fieldOwnCorner;ctx.lineWidth=2;
            ctx.beginPath();ctx.moveTo(x,y+12);ctx.lineTo(x,y);ctx.lineTo(x+12,y);
            ctx.moveTo(x+w-12,y+h);ctx.lineTo(x+w,y+h);ctx.lineTo(x+w,y+h-12);ctx.stroke();
        }
    }
}
