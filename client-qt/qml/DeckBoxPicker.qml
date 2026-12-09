import QtQuick
import "Theme.js" as Theme
import "CardGeometry.js" as Geometry

// 选择态只驱动桌面相机；卡盒和卡组始终留在原来的桌面场景中。
Item {
    id:picker
    property var sourceBox
    property var projectionItem
    readonly property real openTableScale:sourceBox?Math.min(760,width*0.82)/sourceBox.width:1
    function finalPoint(v){
        const b=sourceBox,q=Geometry.stackLift(v.z,b.fieldX+v.x,b.fieldY+v.y,0,b.cameraDistance)
        return Qt.point(width/2+(v.x+q.x-b.width/2)*openTableScale,
                        height*0.78+(v.y+q.y-b.height/2)*openTableScale)
    }
    readonly property point finalLightSource:sourceBox?finalPoint({x:sourceBox.width/2,y:-5,z:sourceBox.bodyHeight-6}):Qt.point(width/2,height/2)
    readonly property real finalLidTop:{
        if(!sourceBox)return height/2
        return Math.min(...sourceBox.lidProfile(1).map(p=>finalPoint(sourceBox.lidVertex(0,p,1)).y))
    }
    readonly property real projectionBottom:finalLightSource.y-Math.max(48,height*0.07,finalLightSource.y-finalLidTop+14)
    readonly property real projectionSpace:Math.max(80,projectionBottom-Math.max(18,Math.min(28,height*0.025)))
    property var files:[]
    property var currentSections:[]
    property var previewSections:currentSections
    property string previewFile:""
    property string loadedPreviewFile:""
    property bool targetOpen:false
    property real zoom:targetOpen?1:0
    readonly property bool opened:targetOpen && zoom>=0.999 && sourceBox && sourceBox.opening>=0.999
    readonly property var contentItem:sourceBox?sourceBox.contentItem:null
    signal deckChosen(var file)
    objectName:"practiceDeckPicker"
    anchors.fill:parent;z:8
    visible:targetOpen || zoom>0
    Behavior on zoom {NumberAnimation {duration:480;easing.type:Easing.InOutCubic}}
    function open(){files=client.deckFiles();previewSections=currentSections;previewFile="";loadedPreviewFile="";targetOpen=true}
    function close(){targetOpen=false;previewDelay.stop()}
    function preview(file){if(opened && String(file)!==previewFile){previewFile=String(file);previewDelay.restart()}}
    function cancelPreview(file){if(previewDelay.running && String(file)===previewFile){previewDelay.stop();previewFile=""}}
    function updateProjection(){
        if(!projectionItem || !sourceBox)return
        const p=sourceBox.projectionSource
        projectionItem.lightSource=sourceBox.mapToItem(picker,p.x,p.y)
        projectionItem.refreshBeam()
    }
    Component.onCompleted:Qt.callLater(updateProjection)
    onOpenedChanged:Qt.callLater(updateProjection)
    onWidthChanged:Qt.callLater(updateProjection)
    onHeightChanged:Qt.callLater(updateProjection)
    Timer {id:previewDelay;interval:200;onTriggered:if(picker.opened){picker.previewSections=client.previewDeck(picker.previewFile);picker.loadedPreviewFile=picker.previewFile}}
    Timer {
        // 相机停止后不再每帧重画光束，避免静态投影持续占用动画的绘制时间。
        interval:16;repeat:true;running:picker.visible && !picker.opened
        // 场地矩阵、相机缩放及布局会在同一帧更新；完成后再读取光源的最终坐标。
        onTriggered:picker.updateProjection()
    }
    Shortcut {sequence:"Escape";enabled:picker.targetOpen;onActivated:picker.close()}
    UiButton {
        objectName:"deckBoxPickerClose";text:"×";Accessible.name:"关闭卡盒"
        anchors.right:parent.right;anchors.rightMargin:18;anchors.bottom:parent.bottom;anchors.bottomMargin:18
        opacity:picker.zoom;onClicked:picker.close()
    }
}
