import "Theme.js" as Theme
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AnimatedDialog {
    id: dialog
    objectName: "practiceOpeningDialog"
    title: "自定义起手练习"
    modal: true
    width: Math.min(1180,parent.width-32)
    height: fixedHeight+(mainRows*mainNaturalWidth+sideRows*sideNaturalWidth)*cardScale*254/177
    property var cards: []
    property var sideCards: []
    property var extraCodes: []
    property var selected: []
    readonly property int maxOpening:20
    property string actionError: ""
    property string movingId:""
    property var movingCard:null
    readonly property int mainRows:Math.max(1,Math.ceil(cards.length/10))
    readonly property int sideRows:Math.max(1,Math.ceil(sideCards.length/15))
    readonly property real gap:6
    readonly property real mainNaturalWidth:(width-leftPadding-rightPadding-gap*9)/10
    readonly property real sideNaturalWidth:(width-leftPadding-rightPadding-gap*14)/15
    readonly property string validationError:cards.length>60?"主卡组最多 60 张":sideCards.length>15?"副卡组最多 15 张":""
    readonly property real fixedHeight:header.implicitHeight+topPadding+bottomPadding+countLabel.implicitHeight+sideLabel.implicitHeight+actions.implicitHeight
        +32+gap*(mainRows+sideRows-2)+(errorLabel.visible?errorLabel.implicitHeight+8:0)
    readonly property real cardScale:Math.min(1,Math.max(0.1,(parent.height-32-fixedHeight)/((mainRows*mainNaturalWidth+sideRows*sideNaturalWidth)*254/177)))
    onOpened: {
        cards=client.deckEditor.sections[0].cards.map((card,i)=>Object.assign({},card,{practiceId:"main-"+i}))
        sideCards=client.deckEditor.sections[2].cards.map((card,i)=>Object.assign({},card,{practiceId:"side-"+i}))
        extraCodes=client.deckEditor.data.extra.slice();selected=[];actionError=""
    }
    onClosed:{if(movingCard)movingCard.destroy();movingCard=null;movingId=""}
    function key(card){return card.practiceId || String(card.instance)}
    function toggle(index,side) {
        if(movingId)return
        const card=(side?sideCards:cards)[index]
        if(!card)return
        if(selected.indexOf(key(card))<0 && selected.length>=maxOpening)return
        if(side){
            if(move(true,index,false,-1) && selected.indexOf(key(card))<0)selected=selected.concat([key(card)])
            return
        }
        const id=key(card),next=selected.slice(),at=next.indexOf(id)
        if(at>=0)next.splice(at,1);else next.push(id)
        selected=next;actionError=""
    }
    function move(fromSide,index,toSide,target) {
        if(movingId)return false
        const source=(fromSide?sideCards:cards).slice()
        if(index<0 || index>=source.length)return false
        const card=source[index]
        if(!toSide && (Number(card.type)&(0x40|0x2000|0x800000|0x4000000))){actionError="这张卡属于额外卡组";return false}
        const area=fromSide?sideGrid:mainGrid,entry=area.itemAtIndex(index)
        const origin=entry?entry.mapToItem(Overlay.overlay,0,0):null
        if(origin){
            movingId=key(card)
            movingCard=moveVisual.createObject(Overlay.overlay,{cardData:card,startX:origin.x,startY:origin.y,startWidth:area.tileWidth})
        }
        source.splice(index,1)
        const destination=fromSide===toSide?source:(toSide?sideCards:cards).slice()
        let position=target<0?destination.length:target
        if(fromSide===toSide && target>index)--position
        position=Math.max(0,Math.min(position,destination.length))
        destination.splice(position,0,card)
        if(fromSide===toSide){if(toSide)sideCards=destination;else cards=destination}
        else if(fromSide){sideCards=source;cards=destination}else{cards=source;sideCards=destination}
        actionError=""
        if(toSide)selected=selected.filter(id=>id!==key(card))
        Qt.callLater(()=>{
            if(!movingCard)return
            const area=toSide?sideGrid:mainGrid
            area.forceLayout()
            const target=area.mapToItem(Overlay.overlay,(position%area.columns)*area.cellWidth,Math.floor(position/area.columns)*area.cellHeight)
            movingCard.endX=target.x;movingCard.endY=target.y;movingCard.endWidth=area.tileWidth;movingCard.begin()
        })
        return true
    }
    Component {
        id:moveVisual
        CardTile {
            id:flight;objectName:"practiceTransferAnimation";z:10000;enabled:false;showName:false;compact:true
            property real startX:0;property real startY:0;property real startWidth:0
            property real endX:startX;property real endY:startY;property real endWidth:startWidth
            property real progress:0
            x:startX+(endX-startX)*progress;y:startY+(endY-startY)*progress
            width:startWidth+(endWidth-startWidth)*progress;height:width*254/177
            function begin(){travel.start()}
            NumberAnimation {id:travel;target:flight;property:"progress";from:0;to:1;duration:280;easing.type:Easing.InOutCubic
                onFinished:{dialog.movingId="";dialog.movingCard=null;flight.destroy()}}
        }
    }
    function practiceDeck(){return {main:cards.map(card=>card.code),extra:extraCodes.slice(),side:sideCards.map(card=>card.code)}}
    component CardArea: GridView {
        id:area
        property bool side:false
        readonly property int columns:side?15:10
        readonly property int rows:side?dialog.sideRows:dialog.mainRows
        readonly property real tileWidth:cellWidth-dialog.gap
        model:side?dialog.sideCards:dialog.cards
        // 整像素单元格及固定容器宽度，防止布局取整后误少放一列。
        cellWidth:Math.floor(Math.min((dialog.width-dialog.leftPadding-dialog.rightPadding)/columns,
            (side?dialog.sideNaturalWidth:dialog.mainNaturalWidth)*dialog.cardScale+dialog.gap))
        cellHeight:tileWidth*254/177+dialog.gap
        Layout.alignment:Qt.AlignHCenter
        Layout.preferredWidth:columns*cellWidth
        Layout.minimumWidth:Layout.preferredWidth
        Layout.maximumWidth:Layout.preferredWidth
        Layout.preferredHeight:rows*cellHeight-dialog.gap
        interactive:false;clip:false
        delegate:Item {
            id:entry
            required property var modelData
            required property int index
            width:area.cellWidth;height:area.cellHeight
            Item {
                id:proxy;width:area.tileWidth;height:width*254/177
                property bool fromSide:area.side
                property int fromIndex:entry.index
                Drag.active:mouse.drag.active;Drag.source:proxy;Drag.keys:["practiceCard"]
                Drag.hotSpot.x:width/2;Drag.hotSpot.y:height/2
                states:State {when:mouse.drag.active;ParentChange {target:proxy;parent:dialog.contentItem} PropertyChanges {target:proxy;z:1000}}
                CardTile {anchors.fill:parent;cardData:entry.modelData;showName:false;visible:dialog.movingId!==dialog.key(entry.modelData);chosen:dialog.selected.indexOf(dialog.key(entry.modelData))>=0
                    opacity:!chosen && dialog.selected.length>=dialog.maxOpening?0.55:1}
            }
            MouseArea {
                id:mouse;objectName:(area.side?"practiceOpeningSideCard-":"practiceOpeningCard-")+entry.index
                enabled:!dialog.movingId
                width:proxy.width;height:proxy.height;hoverEnabled:true;preventStealing:true
                acceptedButtons:Qt.LeftButton|Qt.RightButton;drag.target:proxy
                onEntered:client.inspectCode(entry.modelData.code)
                onReleased:{if(drag.active)proxy.Drag.drop();proxy.x=0;proxy.y=0}
                onClicked:event=>{
                    if(event.button===Qt.RightButton){const side=area.side,index=entry.index;Qt.callLater(()=>dialog.move(side,index,!side,-1))}
                    else dialog.toggle(entry.index,area.side)
                }
            }
        }
        DropArea {
            anchors.fill:parent;keys:["practiceCard"]
            onDropped:event=>{
                const fromSide=event.source.fromSide,fromIndex=event.source.fromIndex,toSide=area.side
                const column=Math.max(0,Math.min(area.columns-1,Math.floor(event.x/area.cellWidth)))
                const target=Math.min(area.count,Math.max(0,Math.floor(event.y/area.cellHeight))*area.columns+column)
                Qt.callLater(()=>dialog.move(fromSide,fromIndex,toSide,target))
                event.acceptProposedAction()
            }
        }
    }
    ColumnLayout {
        anchors.fill:parent;spacing:8
        Label {id:countLabel;objectName:"practiceOpeningCount";text:"主卡组 "+dialog.cards.length+" · 已选 "+dialog.selected.length+" / "+dialog.maxOpening+" 张";color:Theme.own}
        CardArea {id:mainGrid;objectName:"practiceOpeningMainGrid"}
        Label {id:sideLabel;text:"副卡组 "+dialog.sideCards.length;color:Theme.secondary}
        CardArea {id:sideGrid;objectName:"practiceOpeningSideGrid";side:true}
        Label {id:errorLabel;visible:!!text;Layout.fillWidth:true;wrapMode:Text.Wrap;text:dialog.actionError || dialog.validationError;color:Theme.error}
        RowLayout {
            id:actions;Layout.fillWidth:true
            UiButton {text:"清空";enabled:dialog.selected.length>0;onClicked:dialog.selected=[]}
            Item {Layout.fillWidth:true}
            UiButton {text:"取消";onClicked:dialog.close()}
            UiButton {
                objectName:"practiceOpeningConfirm";text:"确定";primary:true
                enabled:dialog.selected.length>0 && dialog.selected.length<=dialog.maxOpening && !dialog.validationError && !dialog.movingId && !client.engine.busy
                onClicked: {
                    const opening=dialog.cards.filter(card=>dialog.selected.indexOf(dialog.key(card))>=0).map(card=>card.code)
                    if(client.engine.startCustomPractice(dialog.practiceDeck(),opening))dialog.close()
                    else dialog.actionError=client.engine.error
                }
            }
        }
    }
}
