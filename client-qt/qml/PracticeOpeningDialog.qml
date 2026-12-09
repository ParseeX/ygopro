import "Theme.js" as Theme
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

AnimatedDialog {
    id: dialog
    objectName: "practiceOpeningDialog"
    title: "自定义起手练习"
    modal: true
    width: Math.min(820,parent.width-40)
    height: Math.min(620,parent.height-48)
    property var cards: []
    property var selected: []
    onOpened: {cards=client.deckEditor.sections[0].cards;selected=[]}
    function toggle(index) {
        const next=selected.slice(),at=next.indexOf(index)
        if(at>=0)next.splice(at,1);else next.push(index)
        selected=next
    }
    ColumnLayout {
        anchors.fill: parent;spacing:12
        Label {objectName:"practiceOpeningCount";text:"已选 "+dialog.selected.length+" 张";color:Theme.own}
        GridView {
            id: grid
            Layout.fillWidth:true;Layout.fillHeight:true;clip:true
            cellWidth:width/8;cellHeight:(cellWidth-8)*254/177+10
            model:dialog.cards
            ScrollBar.vertical:ScrollBar{}
            delegate:CardTile {
                required property var modelData
                required property int index
                objectName:"practiceOpeningCard-"+index
                width:grid.cellWidth-8;height:width*254/177
                cardData:modelData;showName:false;chosen:dialog.selected.indexOf(index)>=0
                onClicked:dialog.toggle(index)
                onHoveredChanged:if(hovered)client.inspectCode(modelData.code)
            }
        }
        RowLayout {
            Layout.fillWidth:true
            UiButton {text:"清空";enabled:dialog.selected.length>0;onClicked:dialog.selected=[]}
            Item {Layout.fillWidth:true}
            UiButton {text:"取消";onClicked:dialog.close()}
            UiButton {
                objectName:"practiceOpeningConfirm";text:"确定";primary:true
                enabled:dialog.selected.length>0 && !client.engine.busy
                onClicked: {
                    const opening=dialog.selected.map(i=>dialog.cards[i].code)
                    if(client.engine.startCustomPractice(client.deckEditor.data,opening))dialog.close()
                }
            }
        }
    }
}
