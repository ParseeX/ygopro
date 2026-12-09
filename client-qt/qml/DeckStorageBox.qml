import QtQuick
import QtQuick.Controls
import "Theme.js" as Theme
import "CardGeometry.js" as Geometry

// 所有面均由同一个三维盒体生成，沿场地相机射线投回桌面，再统一投影。
AbstractButton {
    id: box
    property string deckName: ""
    property bool opened: false
    property bool selectionEnabled:false
    property bool interactionReady:false
    property var files:[]
    signal previewRequested(var file)
    signal previewCancelled(var file)
    signal deckChosen(var file)
    property real fieldX: 307
    property real fieldY: 405
    property real tiltDegrees: 20
    property real cameraDistance: 90 * Math.sqrt(8*8 + 7.8*7.8)
    readonly property real bodyHeight: 112
    readonly property real lidThickness: 2.5
    readonly property real edgeSoftness: 1.5
    readonly property real lift: 0
    readonly property real lidHeight: bodyHeight + lidThickness + lift
    readonly property var projectionSource:pointAt(width/2,-5,bodyHeight-6)
    property real opening: opened ? 1 : 0
    Behavior on opening { NumberAnimation { duration:520;easing.type:Easing.InOutCubic } }
    readonly property real lidAngle:Math.max(0,(opening-0.18)/0.82)*Math.PI*98/180
    readonly property bool innerLid: {
        const a=tiltDegrees*Math.PI/180
        return -Math.sin(lidAngle)*(360+cameraDistance*Math.sin(a)-fieldY)
            +Math.cos(lidAngle)*(cameraDistance*Math.cos(a)-bodyHeight)<0
    }
    readonly property var lidCorners:lidAt(innerLid?bodyHeight+lift:lidHeight,3)
    property alias lidSurface:lid
    function lidAt(z,inset) {
        const n=inset || 0,a=lidAngle,base=bodyHeight+lift,thickness=z-base
        return [[-n,-n],[width+n,-n],[width+n,height+n],[-n,height+n]].map(p=>
            pointAt(p[0],-n+(p[1]+n)*Math.cos(a)-thickness*Math.sin(a),base+(p[1]+n)*Math.sin(a)+thickness*Math.cos(a)))
    }
    function lidProfile(progress=opening) {
        // 硬质盖板只在折角留窄倒角，不用宽圆弧软化轮廓。
        const t=lidThickness,length=height+6,flap=56,bevel=edgeSoftness
        const fold=(90-100*Math.min(1,progress/0.18))*Math.PI/180
        const end=[length+flap*Math.cos(fold),t-flap*Math.sin(fold)]
        function trimCorner(start,corner,finish) {
            function near(point) {
                const dy=point[0]-corner[0],dz=point[1]-corner[1],distance=Math.hypot(dy,dz)
                const amount=Math.min(bevel,distance/2)/Math.max(0.0001,distance)
                return [corner[0]+dy*amount,corner[1]+dz*amount]
            }
            return [start,near(start),near(finish),finish]
        }
        const outer=trimCorner([bevel,t],[length,t],end)
        const inner=trimCorner([bevel,0],[length-t*Math.tan(fold/2),0],
            [end[0]-t*Math.sin(fold),end[1]-t*Math.cos(fold)])
        // 后沿使用与前折角相同的窄倒角，薄盖板保留中间的实体厚度。
        const edge=Math.min(bevel,t/3)
        outer.unshift([0,t-edge]);inner.unshift([0,edge])
        return outer.concat(inner.reverse())
    }
    function lidVertex(x,p,progress=opening) {
        const a=Math.max(0,(progress-0.18)/0.82)*Math.PI*98/180
        return {x:x,y:-3+p[0]*Math.cos(a)-p[1]*Math.sin(a),
            z:bodyHeight+p[0]*Math.sin(a)+p[1]*Math.cos(a)}
    }
    function surfaceNormal(points) {
        // 侧面是凹多边形，首三个点可能在凹角上；必须累加整圈才能判断朝向。
        const normal={x:0,y:0,z:0}
        points.forEach((p,i)=>{const q=points[(i+1)%points.length];normal.x+=(p.y-q.y)*(p.z+q.z);normal.y+=(p.z-q.z)*(p.x+q.x);normal.z+=(p.x-q.x)*(p.y+q.y)})
        return normal
    }
    implicitWidth: 386; implicitHeight: 120
    readonly property int slotCount:5
    padding:0;hoverEnabled:true
    opacity:enabled?1:0.6
    Accessible.name:"当前卡组："+deckName+"，更换卡组"
    function pointAt(px,py,z) {
        const raised=Geometry.stackLift(z,fieldX+px,fieldY+py,tiltDegrees,cameraDistance)
        return {x:px+raised.x,y:py+raised.y}
    }
    function cornersAt(z,inset) {
        const n=inset || 0
        return [[-n,-n],[width+n,-n],[width+n,height+n],[-n,height+n]].map(p=>pointAt(p[0],p[1],z))
    }
    function surfacePath(c,points){
        c.beginPath()
        for(let i=0;i<points.length;++i){
            const p=points[i],prev=points[(i+points.length-1)%points.length],next=points[(i+1)%points.length]
            const before=Math.hypot(prev.x-p.x,prev.y-p.y),after=Math.hypot(next.x-p.x,next.y-p.y)
            const r=Math.min(edgeSoftness,before/3,after/3)
            const a={x:p.x+(prev.x-p.x)*r/Math.max(before,0.001),y:p.y+(prev.y-p.y)*r/Math.max(before,0.001)}
            const b={x:p.x+(next.x-p.x)*r/Math.max(after,0.001),y:p.y+(next.y-p.y)*r/Math.max(after,0.001)}
            if(i===0)c.moveTo(a.x,a.y);else c.lineTo(a.x,a.y)
            c.quadraticCurveTo(p.x,p.y,b.x,b.y)
        }
        c.closePath()
    }
    onLidCornersChanged:{shell.requestPaint();lidShell.requestPaint()}
    onOpeningChanged:lidShell.requestPaint()
    background: Canvas {
        id:shell
        readonly property real margin:300
        x:-margin;y:-margin;width:box.width+margin*2;height:box.height+margin*2
        antialiasing:true
        onPaint: {
            const c=getContext("2d")
            c.reset();c.clearRect(0,0,width,height);c.translate(margin,margin)
            function face(points,fill,stroke) {
                box.surfacePath(c,points);c.fillStyle=fill;c.fill()
                if(stroke){c.strokeStyle=stroke;c.lineWidth=1;c.stroke()}
            }
            function sides(bottom,top,fill,stroke,skipFront) {
                for(let i=0;i<4;++i) {
                    if(skipFront && i===2)continue
                    const j=(i+1)%4,a=bottom[i],b=bottom[j],ta=top[i],tb=top[j]
                    // 背面剔除与卡堆相同，不能强行画出相机看不见的端面。
                    if((b.y-a.y)*(ta.x+tb.x-a.x-b.x)-(b.x-a.x)*(ta.y+tb.y-a.y-b.y)>=0)continue
                    face([a,b,tb,ta],fill,stroke)
                }
            }
            // 接触阴影位于 z=0 的桌面，盒子底部不悬空。
            for(let i=8;i>=0;--i) {
                c.globalAlpha=0.025+(8-i)*0.004
                face([{x:-i,y:-i+3},{x:box.width+i,y:-i+3},{x:box.width+i,y:box.height+i+3},{x:-i,y:box.height+i+3}],"#101e26")
            }
            c.globalAlpha=1
            const base=box.cornersAt(0),rim=box.cornersAt(box.bodyHeight)
            sides(base,rim,"#282c31","#52585f",true)
            // 前沿留取盒凹口，两端包住内盒；凹口也是实体壁面的一部分。
            const frontWall=[box.pointAt(0,box.height,0),box.pointAt(box.width,box.height,0),
                box.pointAt(box.width,box.height,box.bodyHeight),box.pointAt(box.width-18,box.height,box.bodyHeight),
                box.pointAt(box.width-24,box.height,box.bodyHeight-28),box.pointAt(24,box.height,box.bodyHeight-28),
                box.pointAt(18,box.height,box.bodyHeight),box.pointAt(0,box.height,box.bodyHeight)]
            face(frontWall,"#2c3035","#596068")
            // 盒身前沿的包边与拉片同样具有真实高度，不能贴到盒盖平面。
            sides(box.cornersAt(5),box.cornersAt(11),"#202429")
            // 六单位的实体包边与八单位的内壁落差，盒内卡盒贴着内壁摆放。
            const innerTop=box.cornersAt(box.bodyHeight,-6),innerFloor=box.cornersAt(box.bodyHeight-8,-6)
            face(innerFloor,"#202428","#30363c")
            for(let i=0;i<4;++i) {
                const j=(i+1)%4
                if(i===2)continue
                face([rim[i],rim[j],innerTop[j],innerTop[i]],i===0?"#4a5056":"#383e44","#777f87")
                face([innerTop[i],innerTop[j],innerFloor[j],innerFloor[i]],"#2a3036","#41484f")
            }
            // 凹口上沿与背部柔性铰链。
            face([box.pointAt(24,box.height,box.bodyHeight-28),box.pointAt(box.width-24,box.height,box.bodyHeight-28),
                box.pointAt(box.width-24,box.height-6,box.bodyHeight-28),box.pointAt(24,box.height-6,box.bodyHeight-28)],"#4b525a","#777f87")
            for(const x of [box.width*0.22,box.width*0.78])face([box.pointAt(x-9,-4,box.bodyHeight),box.pointAt(x+9,-4,box.bodyHeight),
                box.pointAt(x+9,5,box.bodyHeight),box.pointAt(x-9,5,box.bodyHeight)],"#20252a","#4a5159")
            // 打开后露出的分隔槽与卡组脊背也放在实际盒身内。
            if(box.opening>0.01 && !box.selectionEnabled) {
                c.globalAlpha=box.opening
                for(let i=0;i<box.slotCount;++i) {
                    const x=18+i*(box.width-36)/box.slotCount,w=(box.width-48)/box.slotCount
                    const top=[box.pointAt(x,12,box.bodyHeight-9),box.pointAt(x+w,12,box.bodyHeight-9),
                        box.pointAt(x+w,box.height-12,box.bodyHeight-9),box.pointAt(x,box.height-12,box.bodyHeight-9)]
                    face(top,i%2?"#647781":"#526970","#8a9ca2")
                    for(let j=0;j<3;++j){c.beginPath();const a=box.pointAt(x+5+j*3,18,box.bodyHeight-8),b=box.pointAt(x+5+j*3,box.height-18,box.bodyHeight-8);c.moveTo(a.x,a.y);c.lineTo(b.x,b.y);c.strokeStyle="#89999e";c.lineWidth=1;c.stroke()}
                }
                c.globalAlpha=1
            }
        }
    }
    contentItem: Item {
        Item {
            width:box.width;height:box.height;z:2
            visible:box.selectionEnabled
            opacity:box.opening
            transform:Matrix4x4 {matrix:Geometry.matrix(box.cornersAt(box.bodyHeight-8),width,height)}
            Row {
                id:previousPage;objectName:"previousDeckPage"
                x:deckGrid.x;y:deckGrid.y;width:deckGrid.width;height:deckGrid.height
                property var cards:[]
                visible:deckGrid.changingPage
                Repeater {
                    model:previousPage.cards
                    DeckCaseButton {
                        required property var modelData
                        required property int index
                        objectName:"previousDeckChoice-"+index
                        width:deckGrid.cellWidth;height:deckGrid.cellHeight
                        enabled:false;compact:true
                        // 最后一页不足五盒时，多余位置随过渡淡出，不在结束帧突然消失。
                        opacity:index<box.files.length-Math.floor((deckGrid.contentY-deckGrid.originY)/deckGrid.cellHeight)*5?1:1-deckGrid.opacity
                        deckName:modelData.name;modified:modelData.modified;boxKind:modelData.boxKind || "normal"
                    }
                }
            }
            GridView {
                id:deckGrid;objectName:"practiceDeckGrid"
                enabled:box.selectionEnabled && box.interactionReady && box.opening>=0.999
                x:6;y:6;width:parent.width-12;height:parent.height-12
                clip:true;model:box.files;cellWidth:width/5;cellHeight:height
                boundsBehavior:Flickable.StopAtBounds;flickableDirection:Flickable.VerticalFlick
                property real pendingScrollY:0
                readonly property bool changingPage:pageTransition.running
                function resetPageTransition(){pageTransition.stop();opacity=1;pendingScrollY=contentY}
                function startPageTransition(){
                    // 旧组留在底层，新组直接覆盖淡入；整个过程不露出空盒底。
                    const first=Math.round((contentY-originY)/cellHeight)*5
                    previousPage.cards=box.files.slice(first,first+5)
                    opacity=0
                    contentY=pendingScrollY
                    pageTransition.start()
                }
                function scrollBy(delta){
                    const base=changingPage?pendingScrollY:contentY
                    const next=Math.max(originY,Math.min(originY+Math.max(0,contentHeight-height),base-delta))
                    if(Math.abs(next-base)<0.01)return
                    pendingScrollY=next
                    if(!changingPage)startPageTransition()
                }
                onEnabledChanged:if(!enabled)resetPageTransition()
                onModelChanged:resetPageTransition()
                onHeightChanged:resetPageTransition()
                NumberAnimation {
                    id:pageTransition
                    target:deckGrid;property:"opacity";to:1;duration:180;easing.type:Easing.InOutSine
                    onFinished:{
                        // 快速滚轮只保留最新目标，淡入中不重启动画或积压整串翻页。
                        if(Math.abs(deckGrid.pendingScrollY-deckGrid.contentY)>0.01)
                            Qt.callLater(()=>{if(deckGrid.enabled && !pageTransition.running)deckGrid.startPageTransition()})
                    }
                }
                ScrollBar.vertical:ScrollBar {policy:ScrollBar.AsNeeded;width:3}
                WheelHandler {
                    target:null
                    onWheel:event=>{
                        const delta=event.pixelDelta.y || event.angleDelta.y/120*deckGrid.cellHeight
                        deckGrid.scrollBy(delta)
                        event.accepted=true
                    }
                }
                delegate:Item {
                    required property var modelData
                    required property int index
                    width:deckGrid.cellWidth;height:deckGrid.cellHeight
                    DeckCaseButton {
                        x:0;y:0;width:parent.width;height:parent.height
                        enabled:!deckGrid.changingPage
                        compact:true;deckIndex:index;deckName:modelData.name;modified:modelData.modified
                        boxKind:modelData.boxKind || "normal"
                        onHoveredChanged:{if(hovered)box.previewRequested(modelData.file);else if(!activeFocus)box.previewCancelled(modelData.file)}
                        onActiveFocusChanged:if(activeFocus)box.previewRequested(modelData.file)
                        onClicked:box.deckChosen(modelData.file)
                    }
                }
            }
        }
        Canvas {
            id:lidShell;z:3
            readonly property real margin:300
            x:-margin;y:-margin;width:box.width+margin*2;height:box.height+margin*2
            antialiasing:true
            onPaint: {
                const c=getContext("2d");c.reset();c.translate(margin,margin)
                const profile=box.lidProfile(),left=profile.map(p=>box.lidVertex(-3,p)),right=profile.map(p=>box.lidVertex(box.width+3,p))
                const a=box.tiltDegrees*Math.PI/180
                const camera={x:500-box.fieldX,y:360+box.cameraDistance*Math.sin(a)-box.fieldY,z:box.cameraDistance*Math.cos(a)}
                const faces=[]
                function add(points,color) {
                    const p=points[0],normal=box.surfaceNormal(points)
                    if(normal.x*(camera.x-p.x)+normal.y*(camera.y-p.y)+normal.z*(camera.z-p.z)<=0)return
                    faces.push({points:points,color:color,depth:points.reduce((sum,q)=>sum+q.y*Math.sin(a)+q.z*Math.cos(a),0)/points.length})
                }
                for(let i=0;i<profile.length;++i){
                    const j=(i+1)%profile.length
                    const half=profile.length/2,outer=i<half-1,inner=i>=half && i<profile.length-1
                    const points=[left[i],right[i],right[j],left[j]],normal=box.surfaceNormal(points)
                    // 同一哑光材质接受上方柔光，窄倒角衔接两侧面的明暗。
                    const light=Math.max(0,normal.z/Math.max(0.0001,Math.hypot(normal.x,normal.y,normal.z)))
                    const shade=outer?0.65+0.35*light:0.38+0.62*light
                    const base=outer?[52,57,63]:[101,109,118]
                    add(points,outer || inner?Qt.rgba(base[0]*shade/255,base[1]*shade/255,base[2]*shade/255,1):"#252a30")
                }
                add(left,"#292e34");add(right.slice().reverse(),"#292e34")
                faces.sort((a,b)=>a.depth-b.depth)
                const edges={}
                for(const face of faces){
                    const points=face.points.map(p=>box.pointAt(p.x,p.y,p.z))
                    c.beginPath();c.moveTo(points[0].x,points[0].y)
                    for(let i=1;i<points.length;++i)c.lineTo(points[i].x,points[i].y)
                    c.closePath();c.fillStyle=face.color;c.fill()
                    face.points.forEach((p,i)=>{
                        const q=face.points[(i+1)%face.points.length]
                        const key=[JSON.stringify(p),JSON.stringify(q)].sort().join("|")
                        if(edges[key])edges[key].count++
                        else edges[key]={p:p,q:q,count:1}
                    })
                }
                // 只描可见表面的外轮廓，隐藏的背边与相邻面接缝都不透画出来。
                c.strokeStyle="#596168";c.lineWidth=0.7
                for(const edge of Object.values(edges)){
                    if(edge.count!==1)continue
                    const p=box.pointAt(edge.p.x,edge.p.y,edge.p.z),q=box.pointAt(edge.q.x,edge.q.y,edge.q.z)
                    c.beginPath();c.moveTo(p.x,p.y);c.lineTo(q.x,q.y);c.stroke()
                }
            }
        }
        Item {
            id:lid
            z:4
            objectName:"deckBoxLid"
            width:box.width;height:box.height
            transform:Matrix4x4 {matrix:Geometry.matrix(box.lidCorners,lid.width,lid.height)}
            function projectedOutline(target) {
                // 光束遮挡包含展开后的前折边和盖子厚度，不能只取主盖四角。
                const profile=box.lidProfile(),points=[]
                for(const x of [-3,box.width+3])for(const p of profile){
                    const v=box.lidVertex(x,p),q=box.pointAt(v.x,v.y,v.z)
                    points.push(box.mapToItem(target,q.x,q.y))
                }
                points.sort((a,b)=>a.x-b.x || a.y-b.y)
                function cross(a,b,c){return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)}
                function half(list){const result=[];for(const p of list){while(result.length>1 && cross(result[result.length-2],result[result.length-1],p)<=0)result.pop();result.push(p)}return result}
                const lower=half(points),upper=half(points.slice().reverse())
                return lower.slice(0,-1).concat(upper.slice(0,-1))
            }
            Item {
                anchors.fill:parent
                Rectangle {visible:!box.innerLid;x:24;y:7;width:3;height:parent.height-14;color:"#929da8"}
                Item {
                    anchors.fill:parent;opacity:Math.max(0,1-box.opening*4)
                    Text {
                        x:48;y:23;text:"当前卡组";color:"#d0dcdf"
                        font.family:"Microsoft YaHei UI";font.pixelSize:14;font.weight:Font.Normal
                    }
                    Text {
                        objectName:"practiceDeckName"
                        x:47;y:47;width:parent.width-100
                        text:box.deckName;elide:Text.ElideRight
                        color:"#f3f5f3";font.family:"Microsoft YaHei UI";font.pixelSize:22;font.weight:Font.Medium
                    }
                    Text {
                        anchors.right:parent.right;anchors.rightMargin:28;y:83
                        text:"更换卡组  ›";color:"#c1e8dd";font.family:"Microsoft YaHei UI";font.pixelSize:12
                    }
                }
            }
            // 盒盖超出底面时仍按真实投影后的表面响应点击。
            MouseArea {
                id:lidMouse;anchors.fill:parent;hoverEnabled:true;enabled:!box.selectionEnabled
                cursorShape:Qt.PointingHandCursor
                onClicked:box.clicked()
            }
        }
    }
}
