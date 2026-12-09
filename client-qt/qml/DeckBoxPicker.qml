import QtQuick
import "Theme.js" as Theme

// 选择态只驱动桌面相机；卡盒和卡组始终留在原来的桌面场景中。
Item {
    id:picker
    property var sourceBox
    property var files:[]
    property var currentSections:[]
    property var previewSections:currentSections
    property string previewFile:""
    property bool targetOpen:false
    property real zoom:targetOpen?1:0
    readonly property bool opened:targetOpen && zoom>=0.999 && sourceBox && sourceBox.opening>=0.999
    readonly property var contentItem:sourceBox?sourceBox.contentItem:null
    signal deckChosen(var file)
    objectName:"practiceDeckPicker"
    anchors.fill:parent;z:8
    visible:targetOpen || zoom>0
    Behavior on zoom {NumberAnimation {duration:480;easing.type:Easing.InOutCubic}}
    function open(){files=client.deckFiles();previewSections=currentSections;previewFile="";targetOpen=true}
    function close(){targetOpen=false;previewDelay.stop()}
    function preview(file){if(opened && String(file)!==previewFile){previewFile=String(file);previewDelay.restart()}}
    function cancelPreview(file){if(previewDelay.running && String(file)===previewFile){previewDelay.stop();previewFile=""}}
    function updateProjection(){
        if(!sourceBox)return
        const p=sourceBox.projectionSource
        projection.lightSource=sourceBox.mapToItem(picker,p.x,p.y)
        const lid=sourceBox.lidSurface
        projection.lidTop=Math.min(...[[0,0],[lid.width,0],[lid.width,lid.height],[0,lid.height]].map(p=>lid.mapToItem(picker,p[0],p[1]).y))
        projection.refreshBeam()
    }
    onOpenedChanged:Qt.callLater(updateProjection)
    onWidthChanged:Qt.callLater(updateProjection)
    onHeightChanged:Qt.callLater(updateProjection)
    Timer {id:previewDelay;interval:200;onTriggered:if(picker.opened)picker.previewSections=client.previewDeck(picker.previewFile)}
    Timer {
        // 相机停止后不再每帧重画光束，避免静态投影持续占用动画的绘制时间。
        interval:16;repeat:true;running:picker.visible && !picker.opened
        // 场地矩阵、相机缩放及布局会在同一帧更新；完成后再读取光源的最终坐标。
        onTriggered:picker.updateProjection()
    }
    Shortcut {sequence:"Escape";enabled:picker.targetOpen;onActivated:picker.close()}
    DeckProjection {
        id:projection;objectName:"pickerDeckProjection"
        sections:picker.previewSections;enabled:false
        beamOccluder:picker.sourceBox.lidSurface
        property point lightSource:Qt.point(picker.width/2,picker.height/2)
        property real lidTop:lightSource.y
        maximumWidth:Math.min(560,picker.width*0.68)
        availableHeight:Math.max(80,lightSource.y-beamLength-(picker.width<800?80:40))
        beamLength:Math.max(48,picker.height*0.07,lightSource.y-lidTop+14);sourceX:lightSource.x-x
        x:(picker.width-width)/2;y:lightSource.y-height-beamLength
        opacity:Math.max(0,(picker.zoom-0.45)/0.55)
    }
    UiButton {
        objectName:"deckBoxPickerClose";text:"×";Accessible.name:"关闭卡盒"
        anchors.right:parent.right;anchors.rightMargin:18;anchors.bottom:parent.bottom;anchors.bottomMargin:18
        opacity:picker.zoom;onClicked:picker.close()
    }
}
