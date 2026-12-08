.pragma library

// 以带卡套实卡的观感校准：每张增加相同高度，40 张明显厚于 15 张。
function stackDepth(count) { return Math.max(0, count - 1) * 0.65 }
// 卡堆共用高度轴消失点，升高时左右分向外侧，远近卡堆保持同一透视关系。
function stackLift(depth, centerX, centerY) {
    const scale = 1 / (1 - depth / 1400)
    return {scale: scale, x: (centerX - 500) * (scale - 1), y: (centerY - 1440) * (scale - 1)}
}
function pose(corners, rotation) {
    const center = {x: 0, y: 0}
    for(const point of corners) { center.x += point.x / 4; center.y += point.y / 4 }
    return {corners: corners, center: center, rotation: rotation || 0}
}
function rectangle(x, y, width, height, rotation) {
    const cx = x + width / 2, cy = y + height / 2, a = (rotation || 0) * Math.PI / 180
    return pose([[-width/2,-height/2],[width/2,-height/2],[width/2,height/2],[-width/2,height/2]].map(p => ({
        x: cx + p[0]*Math.cos(a)-p[1]*Math.sin(a), y: cy+p[0]*Math.sin(a)+p[1]*Math.cos(a)})), rotation)
}
function normalized(value) {
    return value.corners ? value : rectangle(value.x,value.y,value.width,value.width*254/177,value.rotation)
}
function interpolate(source, destination, progress) {
    const from = normalized(source), to = normalized(destination)
    const delta = ((to.rotation-from.rotation+540)%360)-180
    const angle = (from.rotation+delta*progress)*Math.PI/180
    const center = {x: from.center.x+(to.center.x-from.center.x)*progress,
        y: from.center.y+(to.center.y-from.center.y)*progress}
    function unrotate(point, p) {
        const a=-p.rotation*Math.PI/180, x=point.x-p.center.x, y=point.y-p.center.y
        return {x: x*Math.cos(a)-y*Math.sin(a), y: x*Math.sin(a)+y*Math.cos(a)}
    }
    return pose(from.corners.map((point,i) => {
        const a=unrotate(point,from), b=unrotate(to.corners[i],to)
        const x=a.x+(b.x-a.x)*progress, y=a.y+(b.y-a.y)*progress
        return {x: center.x+x*Math.cos(angle)-y*Math.sin(angle), y: center.y+x*Math.sin(angle)+y*Math.cos(angle)}
    }), from.rotation+delta*progress)
}
// 单位矩形到真实四边形的单应变换；终点与场地使用相同的四角，不切换绘制比例。
function matrix(corners) {
    const a=corners[0], b=corners[1], c=corners[2], d=corners[3]
    const dx1=b.x-c.x, dx2=d.x-c.x, dx3=a.x-b.x+c.x-d.x
    const dy1=b.y-c.y, dy2=d.y-c.y, dy3=a.y-b.y+c.y-d.y
    const determinant=dx1*dy2-dx2*dy1
    const g=Math.abs(determinant)>0.00001 ? (dx3*dy2-dx2*dy3)/determinant : 0
    const h=Math.abs(determinant)>0.00001 ? (dx1*dy3-dx3*dy1)/determinant : 0
    return Qt.matrix4x4((b.x-a.x+g*b.x)/177,(d.x-a.x+h*d.x)/254,0,a.x,
                       (b.y-a.y+g*b.y)/177,(d.y-a.y+h*d.y)/254,0,a.y,
                       0,0,1,0, g/177,h/254,0,1)
}
