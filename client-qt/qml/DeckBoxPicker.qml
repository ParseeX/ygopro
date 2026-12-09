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
    readonly property bool opened:targetOpen && zoom>=0.999
    readonly property var contentItem:sourceBox?sourceBox.contentItem:null
    signal deckChosen(var file)
    objectName:"practiceDeckPicker"
    anchors.fill:parent;z:8
    visible:targetOpen || zoom>0
    Behavior on zoom {NumberAnimation {duration:480;easing.type:Easing.InOutCubic}}
    function open(){files=client.deckFiles();previewSections=currentSections;previewFile="";targetOpen=true}
    function close(){targetOpen=false;previewDelay.stop()}
    function preview(file){if(String(file)!==previewFile){previewFile=String(file);previewDelay.restart()}}
    Timer {id:previewDelay;interval:70;onTriggered:picker.previewSections=client.previewDeck(picker.previewFile)}
    Timer {
        interval:16;repeat:true;running:picker.visible
        // 场地矩阵、相机缩放及布局会在同一帧更新；完成后再读取光源的最终坐标。
        onTriggered:{const p=picker.sourceBox.projectionSource;projection.lightSource=picker.sourceBox.mapToItem(picker,p.x,p.y);projection.refreshBeam()}
    }
    Shortcut {sequence:"Escape";enabled:picker.targetOpen;onActivated:picker.close()}
    DeckProjection {
        id:projection;objectName:"pickerDeckProjection"
        sections:picker.previewSections;enabled:false
        beamOccluder:picker.sourceBox.lidSurface
        property point lightSource:Qt.point(picker.width/2,picker.height/2)
        maximumWidth:Math.min(560,picker.width*0.68)
        availableHeight:Math.max(80,lightSource.y-beamLength-(picker.width<800?80:40))
        beamLength:Math.max(48,picker.height*0.07);sourceX:lightSource.x-x
        x:(picker.width-width)/2;y:lightSource.y-height-beamLength
        opacity:Math.max(0,(picker.zoom-0.45)/0.55)
    }
    UiButton {
        objectName:"deckBoxPickerClose";text:"×";Accessible.name:"关闭卡盒"
        anchors.right:parent.right;anchors.rightMargin:18;anchors.bottom:parent.bottom;anchors.bottomMargin:18
        opacity:picker.zoom;onClicked:picker.close()
    }
}
