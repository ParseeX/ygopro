import QtQuick
import QtTest
import "../../qml" as App

Item {
    App.Main {id:ui;width:1440;height:940;avatarLookupEnabled:false}
    TestCase {
        name:"PracticeHome";when:windowShown
        function item(name){const result=findChild(ui,name);verify(result!==null,name);return result}
        function test_preparationAndCustomOpening(){
            if(!testDriver.practiceDataRoot()){skip("需要本地引擎资源");return}
            verify(client.loadData("file:///"+testDriver.practiceDataRoot().replace(/\\/g,"/")))
            client.enableHome();testDriver.enablePracticeAnimations()
            verify(!client.session.active);verify(!client.engine.busy)
            compare((client.scene.ownHand || []).length,0)
            compare(client.scene.ownDeck.length,client.deckEditor.data.main.length)
            compare(client.scene.ownExtra.length,client.deckEditor.data.extra.length)
            const prep=item("practicePreparation"),random=item("practiceRandomStart"),custom=item("practiceCustomStart")
            verify(prep.visible);compare(random.text,"随机起手练习");compare(custom.text,"自定义起手练习")
            verify(random.mapToItem(prep,0,0).x<custom.mapToItem(prep,0,0).x)
            for(const size of [[1100,760],[1920,1080]]) {
                ui.width=size[0];ui.height=size[1];wait(100)
                const stage=item("duelStage"),point=prep.mapToItem(stage,0,0)
                verify(point.x>=0 && point.x+prep.width<=stage.width)
                verify(point.y+prep.height<=stage.height && point.y>stage.height*0.65)
            }
            mouseClick(custom);const dialog=item("practiceOpeningDialog");tryCompare(dialog,"opened",true)
            const confirm=findChild(dialog.contentItem,"practiceOpeningConfirm");verify(!confirm.enabled)
            for(let i=0;i<7;++i)mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-"+i))
            compare(dialog.selected.length,7);verify(confirm.enabled)
            mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-0"));compare(dialog.selected.length,6)
            mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-0"));compare(dialog.selected.length,7)
            client.session.chainMode=1
            mouseClick(confirm)
            tryVerify(()=>client.session.practiceMode && !client.engine.busy && client.session.info.phase===4,15000)
            compare(client.scene.ownHand.length,7);compare(client.scene.ownDeck.length,client.deckEditor.data.main.length-7)
            verify(!prep.visible);const undo=item("homeUndo"),timing=item("handTimingControls"),stage=item("duelStage")
            compare(undo.text,"撤销上一步");verify(undo.visible)
            waitForRendering(ui.contentItem);wait(100)
            const up=undo.mapToItem(stage,0,0),tp=timing.mapToItem(stage,0,0)
            verify(up.y+undo.height<tp.y,JSON.stringify({up:up,undoH:undo.height,tp:tp}))
            verify(Math.abs(up.x+undo.width-tp.x-timing.width)<1,JSON.stringify({up:up,undoW:undo.width,tp:tp,timingW:timing.width}))
            mouseClick(item("homeRestart"));tryVerify(()=>!client.session.active && prep.visible)
            compare((client.scene.ownHand || []).length,0)
            mouseClick(random);tryVerify(()=>client.session.practiceMode && !client.engine.busy && client.session.info.phase===4,15000)
            compare(client.scene.ownHand.length,5)
            client.engine.stopPractice()
            ui.editHomeDeck();const editor=item("deckEditorDialog");editor.close();wait(100)
            verify(!client.session.active);verify(prep.visible)
            mouseClick(item("practiceChangeDeck"));const picker=item("practiceDeckPicker");tryCompare(picker,"opened",true)
            verify(picker.files.length>0);picker.close()
            client.engine.stopPractice()
        }
    }
}
