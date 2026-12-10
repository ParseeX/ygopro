import QtQuick
import QtTest
import "../../qml" as App

Item {
    App.Main {id:ui;width:1440;height:940;avatarLookupEnabled:false}
    TestCase {
        name:"PracticeHome";when:windowShown
        function item(name){const result=findChild(ui.contentItem,name) || findChild(ui,name);verify(result!==null,name);return result}
        function test_centralLightPreview(){
            if(!testDriver.practiceDataRoot()){skip("需要本地引擎资源");return}
            verify(client.loadData("file:///"+testDriver.practiceDataRoot().replace(/\\/g,"/")))
            client.enableHome();ui.width=1440;ui.height=940
            mouseClick(item("practiceRandomStart"));tryVerify(()=>client.session.practiceMode && !client.engine.busy && client.session.info.phase===4,15000)
            const animation=item("duelAnimations");tryCompare(animation,"presentationBusy",false)
            for(const style of ["summon","activate"]){
                animation.play({kind:"showCard",style:style,card:{code:89631139,known:true}})
                const show=animation.flights[0];findChild(show,"showCardTimeline").pause();show.progress=0.32
                waitForRendering(ui.contentItem);wait(120)
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/central-"+style+".png")
                animation.clear()
            }
            client.engine.stopPractice()
        }
        function test_homeActionsFadeWithoutDisabledStyle(){
            if(!testDriver.practiceDataRoot()){skip("需要本地引擎资源");return}
            verify(client.loadData("file:///"+testDriver.practiceDataRoot().replace(/\\/g,"/")))
            client.enableHome()
            const picker=item("practiceDeckPicker"),actions=item("practicePreparation")
            const buttons=["practiceRandomStart","practiceCustomStart","homeConnect","homeMatch"].map(item)
            function check(){
                for(const button of buttons){compare(button.background.opacity,1,"父容器禁止点击不能额外降低按钮透明度");compare(button.contentItem.children[0].opacity,1)}
                compare(actions.opacity,1-picker.zoom)
            }
            check();picker.open();check()
            for(let i=0;i<12;++i){wait(40);check();verify(!buttons[0].enabled)}
            tryCompare(picker,"opened",true);picker.close();check()
            for(let i=0;i<12;++i){wait(40);check()}
            tryCompare(picker,"visible",false);check();verify(buttons[0].enabled)
        }
        function test_openProjectionEditsPreviewedDeck(){
            if(!testDriver.practiceDataRoot()){skip("需要本地引擎资源");return}
            verify(client.loadData("file:///"+testDriver.practiceDataRoot().replace(/\\/g,"/")))
            client.enableHome()
            const picker=item("practiceDeckPicker"),projection=item("homeDeckProjection"),editor=item("deckEditorDialog")
            picker.open();tryCompare(picker,"opened",true)
            verify(picker.files.length>0)
            const file=String(picker.files[picker.files.length-1].file)
            picker.preview(file);tryCompare(picker,"loadedPreviewFile",file)
            tryVerify(()=>!projection.loading)
            verify(projection.enabled)
            mouseClick(item("deckProjectionPointer"))
            tryCompare(editor,"opened",true);tryCompare(editor,"reveal",1)
            compare(decodeURI(String(client.deckEditor.file)),decodeURI(file));tryCompare(picker,"visible",false)
            editor.close();tryCompare(editor,"visible",false)
        }
        function test_projectionStraightPath_data(){
            return [{tag:"40-small",count:40,w:1100,h:760},{tag:"60-small",count:60,w:1100,h:760},
                    {tag:"40-large",count:40,w:1920,h:1080},{tag:"60-large",count:60,w:1920,h:1080}]
        }
        function test_projectionStraightPath(data){
            if(!testDriver.practiceDataRoot()){skip("需要本地引擎资源");return}
            verify(client.loadData("file:///"+testDriver.practiceDataRoot().replace(/\\/g,"/")))
            client.enableHome()
            const projection=item("homeDeckProjection"),picker=item("practiceDeckPicker")
            ui.width=data.w;ui.height=data.h
            const saved=client.deckEditor.sections
            projection.sections=[data.count,15,15].map((count,index)=>({cards:Array.from({length:count},(_,i)=>{
                const cards=saved[index].cards.length?saved[index].cards:saved[0].cards
                return cards[i%cards.length]
            })}))
            tryVerify(()=>!projection.loading && projection.mainCount===data.count,10000)
            wait(100)
            function frame(){return {p:picker.zoom,x:projection.x,y:projection.y,width:projection.width,height:projection.height}}
            const closed=frame(),samples=[]
            picker.open()
            for(let i=0;i<28;++i){wait(20);samples.push(frame());compare(projection.opacity,1)}
            tryCompare(picker,"opened",true)
            const opened=frame()
            picker.close()
            for(let i=0;i<28;++i){wait(20);samples.push(frame());compare(projection.opacity,1)}
            tryCompare(picker,"visible",false)
            projection.sections=Qt.binding(()=>picker.targetOpen?picker.previewSections:client.deckEditor.sections)
            for(const sample of samples)for(const key of ["x","y","width","height"]){
                const expected=closed[key]+(opened[key]-closed[key])*sample.p
                verify(Math.abs(sample[key]-expected)<0.75,
                       "开合盖应沿两端点直达，不在中途改变轨迹 "+JSON.stringify({key:key,progress:sample.p,actual:sample[key],expected:expected}))
            }
        }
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
            const connect=item("homeConnect"),match=item("homeMatch"),box=item("practiceChangeDeck")
            compare(connect.text,"自定义联机");compare(match.text,"MyCard竞技匹配")
            compare(box.deckName,client.deckEditor.title)
            const readyProjection=item("homeDeckProjection")
            tryVerify(()=>!readyProjection.loading && readyProjection.mainCount===client.deckEditor.data.main.length,10000)
            const homeSizes=[]
            function playerGeometry(){
                const frame=item("playerFrame-0"),avatar=item("playerAvatar-0"),life=item("playerLife-0"),score=item("playerScore-0")
                return {width:frame.width,height:frame.height,avatar:avatar.width,font:life.font.pixelSize,score:score.width}
            }
            for(const size of [[1100,760],[1920,1080]]) {
                ui.width=size[0];ui.height=size[1];wait(100)
                homeSizes.push(playerGeometry())
                const hud=item("fieldStatusPanel")
                hud.accountLoggedIn=true
                compare(playerGeometry(),homeSizes[homeSizes.length-1],"登录只替换内容，不改变尺寸")
                hud.accountLoggedIn=Qt.binding(()=>client.mycard.loggedIn)
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/home-"+size[0]+".png")
                const stage=item("duelStage"),point=prep.mapToItem(stage,0,0)
                verify(point.x>=0 && point.x+prep.width<=stage.width)
                verify(point.y+prep.height<=stage.height && point.y>stage.height*0.65)
                const buttons=[random,custom,connect,match]
                for(let i=0;i<buttons.length;++i) {
                    const p=buttons[i].mapToItem(prep,0,0)
                    verify(buttons[i].mapToItem(stage,0,0).y>=box.mapToItem(stage,0,box.height).y)
                    verify(p.x>=0 && p.x+buttons[i].width<=prep.width+1)
                    if(i)verify(p.x>buttons[i-1].mapToItem(prep,0,0).x)
                    verify(Math.abs(buttons[i].width-buttons[0].width)<=1,"四个入口等宽 "+JSON.stringify(buttons.map(b=>b.width)))
                    verify(!buttons[i].primary,"四个首页入口采用同一种按钮样式")
                }
                // 用独立的三维相机投影校验实际盒盖四角；能抓住先画假侧面再整体压平的错误。
                const lid=item("deckBoxLid"),plane=item("duelPlane")
                const angle=box.tiltDegrees*Math.PI/180,s=Math.sin(angle),c=Math.cos(angle),d=box.cameraDistance
                const k=d-360*s,offset=360*c*k/(d+360*s),z=box.lidHeight
                const corners=[[0,0,-3,-3],[lid.width,0,box.width+3,-3],
                    [lid.width,lid.height,box.width+3,box.height+3],[0,lid.height,-3,box.height+3]]
                const profile=box.lidProfile(),left=profile.map(p=>box.lidVertex(-3,p)),right=profile.map(p=>box.lidVertex(box.width+3,p)).reverse()
                verify(box.surfaceNormal(left).x<0 && box.surfaceNormal(right).x>0,"凹形前盖的两端法线方向相反，不能错画右侧背面")
                verify(Math.max(...profile.map(p=>p[1]))-Math.min(...profile.map(p=>p[1]))>box.bodyHeight*0.45,"闭合前盖要垂下约半个盒身")
                for(const p of corners) {
                    const x=box.x+p[2],y=box.y+p[3],depth=d+(360-y)*s-z*c
                    const expected=plane.parent.mapToItem(stage,500+k*(x-500)/depth,offset+k*((y-360)*c-z*s)/depth)
                    const actual=lid.mapToItem(stage,p[0],p[1])
                    verify(Math.abs(actual.x-expected.x)<0.05 && Math.abs(actual.y-expected.y)<0.05,
                        "卡盒顶面必须与场地相机一致 "+JSON.stringify({actual:actual,expected:expected}))
                }
            }
            const projection=item("homeDeckProjection"),savedSections=client.deckEditor.sections,closedUnits={}
            const fullSections=[60,15,15].map((count,index)=>({cards:Array.from({length:count},(_,i)=>{
                const cards=savedSections[index].cards.length?savedSections[index].cards:savedSections[0].cards
                return cards[i%cards.length]
            })}))
            projection.sections=fullSections
            tryVerify(()=>!projection.loading && findChild(projection,"projectedDeckCard-0-59")!==null,10000)
            for(const size of [[1100,760],[1920,1080]]) {
                ui.width=size[0];ui.height=size[1];wait(100)
                verify(projection.y>=20);verify(projection.height<=projection.maximumHeight+1)
                closedUnits[size[0]]=projection.unit
                const finalCard=item("projectedDeckCard-0-59"),p=finalCard.mapToItem(projection,0,0)
                verify(p.y+finalCard.height<=projection.height)
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/home-60-"+size[0]+".png")
            }
            projection.sections=Qt.binding(()=>item("practiceDeckPicker").targetOpen?item("practiceDeckPicker").previewSections:client.deckEditor.sections)
            mouseClick(custom);const dialog=item("practiceOpeningDialog");tryCompare(dialog,"opened",true)
            if(captureDirectory){wait(150);grabImage(ui.contentItem).save(captureDirectory+"/custom-real.png")}
            const confirm=findChild(dialog.contentItem,"practiceOpeningConfirm");verify(!confirm.enabled)
            for(let i=0;i<7;++i)mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-"+i))
            compare(dialog.selected.length,7);verify(confirm.enabled)
            mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-0"));compare(dialog.selected.length,6)
            mouseClick(findChild(dialog.contentItem,"practiceOpeningCard-0"));compare(dialog.selected.length,7)
            client.session.chainMode=1
            mouseClick(confirm)
            tryVerify(()=>client.session.practiceMode && !client.engine.busy && client.session.info.phase===4,15000)
            compare(client.scene.ownHand.length,7);compare(client.scene.ownDeck.length,client.deckEditor.data.main.length-7)
            compare(client.scene.opponentHand.length,7);compare(client.scene.opponentDeck.length,33)
            verify(item("opponentHandRow").visible);verify(item("playerFrame-1").visible)
            compare(item("playerLife-1").text,"8000");compare(client.session.info.opponentName,"机器人")
            verify(!item("fieldStatusPanel").homeProfile)
            for(const [index,size] of [[1100,760],[1920,1080]].entries()) {
                ui.width=size[0];ui.height=size[1];waitForRendering(ui.contentItem)
                const actual=playerGeometry(),expected=homeSizes[index]
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/duel-"+size[0]+".png")
                for(const key of Object.keys(expected))verify(Math.abs(actual[key]-expected[key])<0.01,
                    "首页与对局的信息卡尺寸相同："+key+" "+actual[key]+" / "+expected[key])
            }
            verify(!prep.visible);const undo=item("homeUndo"),timing=item("handTimingControls"),stage=item("duelStage")
            compare(undo.text,"撤销上一步");verify(undo.visible)
            const restart=item("homeRestart"),opponent=item("playerFrame-1")
            verify(restart.mapToItem(stage,0,0).y>opponent.mapToItem(stage,0,opponent.height).y)
            waitForRendering(ui.contentItem);wait(100)
            const up=undo.mapToItem(stage,0,0),tp=timing.mapToItem(stage,0,0)
            verify(up.y+undo.height<tp.y,JSON.stringify({up:up,undoH:undo.height,tp:tp}))
            verify(Math.abs(up.x-tp.x)<1,"撤销与下排第一颗按钮对齐")
            const save=item("practiceSaveReplay"),sp=save.mapToItem(stage,0,0)
            verify(save.visible);tryCompare(save,"enabled",true);compare(save.text,"保存录像")
            verify(sp.x>up.x);verify(Math.abs(sp.y-up.y)<1)
            const ep=restart.mapToItem(stage,0,0);compare(restart.text,"退出练习");verify(ep.x>sp.x);verify(Math.abs(ep.y-up.y)<1);verify(Math.abs(ep.x+restart.width-tp.x-timing.width)<1)
            mouseClick(item("homeRestart"))
            verify(client.session.active);verify(item("duelAnimations").exitingPractice)
            if(captureDirectory){wait(160);grabImage(ui.contentItem).save(captureDirectory+"/practice-collecting.png")}
            tryVerify(()=>!client.session.active && prep.visible)
            compare((client.scene.ownHand || []).length,0)
            mouseClick(random);tryVerify(()=>client.session.practiceMode && !client.engine.busy && client.session.info.phase===4,15000)
            compare(client.scene.ownHand.length,5)
            client.engine.stopPractice()
            const currentDetail=JSON.stringify(client.detail),pointer=item("deckProjectionPointer")
            mouseMove(pointer,10,10);tryCompare(projection,"hoverLift",3);compare(JSON.stringify(client.detail),currentDetail)
            mouseMove(pointer,pointer.width-10,pointer.height-10);compare(JSON.stringify(client.detail),currentDetail)
            verify(!item("projectedDeckCard-0-0").hovered)
            mouseClick(pointer);const editor=item("deckEditorDialog");tryCompare(editor,"opened",true);tryCompare(editor,"reveal",1);editor.close();tryCompare(editor,"visible",false)
            verify(!client.session.active);verify(prep.visible)
            tryCompare(item("homeDeckProjection"),"opacity",1)
            mouseClick(item("practiceChangeDeck"));const picker=item("practiceDeckPicker")
            const openingGrid=findChild(picker.contentItem,"practiceDeckGrid")
            verify(!openingGrid.enabled,"视角与盒盖到位前禁止内部卡盒交互")
            const unopenedChoice=findChild(picker.contentItem,"practiceDeckChoice-0")
            if(unopenedChoice)mouseMove(unopenedChoice,unopenedChoice.width/2,unopenedChoice.height/2)
            wait(100);compare(picker.previewFile,"");verify(!openingGrid.enabled)
            const movingProjection=item("homeDeckProjection")
            const startWidth=movingProjection.width
            for(let frame=0;frame<4;++frame){
                wait(60)
                compare(movingProjection.opacity,1,"开盖期间始终使用同一份可见投影")
                verify(movingProjection.visible)
            }
            if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/deck-opening.png")
            tryCompare(picker,"opened",true);tryCompare(openingGrid,"enabled",true)
            verify(movingProjection.width>startWidth,"投影连续放大到开盖尺寸")
            const settledY=movingProjection.y,settledWidth=movingProjection.width
            wait(100)
            compare(movingProjection.y,settledY,"盖板到位后不再顶动投影")
            compare(movingProjection.width,settledWidth)
            tryCompare(item("fieldStatusPanel"),"opacity",0)
            verify(picker.files.length>0);tryCompare(box,"opening",1)
            tryCompare(prep,"visible",false)
            wait(80)
            if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/deck-box-real.png")
            const grid=findChild(picker.contentItem,"practiceDeckGrid"),actualFiles=picker.files
            const originalFile=String(client.deckEditor.file),originalData=JSON.stringify(client.deckEditor.data)
            const hoveredChoice=findChild(picker.contentItem,"practiceDeckChoice-0")
            mouseMove(hoveredChoice,hoveredChoice.width/2,hoveredChoice.height/2);wait(120)
            mouseClick(hoveredChoice,hoveredChoice.width/2,hoveredChoice.height/2,Qt.RightButton)
            if(captureDirectory){wait(150);grabImage(ui.contentItem).save(captureDirectory+"/deck-closing.png")}
            tryCompare(picker,"visible",false);compare(String(client.deckEditor.file),originalFile)
            compare(JSON.stringify(client.deckEditor.data),originalData);verify(prep.visible)
            mouseClick(box);tryCompare(picker,"opened",true)
            picker.files=Array.from({length:30},(_,i)=>({name:["黑猫卡牌","GENESYS 肃声","青眼白龙构筑","王之仆人黑魔术师","终极","超量卡组","效果怪兽卡组","魔法卡组","陷阱卡组","通常怪兽卡组"][i%10],boxKind:["synchro","ritual","fusion","pendulum","link","xyz","effect","spell","trap","normal"][i%10],modified:"2026-12-10 12:34",file:actualFiles[i%actualFiles.length].file}))
            for(const size of [[1100,760],[1920,1080]]) {
                ui.width=size[0];ui.height=size[1];wait(500)
                compare(Math.round(grid.width/grid.cellWidth),5)
                verify(grid.height>=grid.cellHeight-1,"完整显示一排竖式卡盒")
                verify(item("tabletopCameraRig").scale>1,"整张桌子一起推进")
                compare(item("duelField").tiltDegrees,0)
                const projected=item("homeDeckProjection"),source=box.projectionSource,sourceOnStage=box.mapToItem(stage,source.x,source.y)
                verify(Math.abs(projected.y+projected.height+projected.beamLength-sourceOnStage.y)<2,"光束始终连接盒身背面的镜头")
                grid.positionViewAtBeginning();wait(50)
                const title=findChild(picker.contentItem,"practiceDeckTitle-1")
                verify(!title.truncated,"名称直接排在盒面")
                compare(title.color,findChild(picker.contentItem,"deckDateText-1").color,"两张贴纸采用统一字色")
                const firstBox=findChild(picker.contentItem,"practiceDeckChoice-0")
                compare(firstBox.width,grid.cellWidth,"卡盒之间不留额外空隙")
                const outline=box.lidSurface.projectedOutline(stage)
                const lidTop=Math.min(...outline.map(p=>p.y)),lidBottom=Math.max(...outline.map(p=>p.y))
                const caseHeight=Math.abs(firstBox.mapToItem(stage,0,firstBox.height).y-firstBox.mapToItem(stage,0,0).y)
                verify(lidBottom-lidTop<caseHeight*0.45,"竖起的盒盖只露出窄幅内侧，不能大幅后仰")
                verify(projected.y+projected.height<lidTop,"投影卡表应在完整盒盖（含前折边）上方 "+JSON.stringify({size:size,bottom:projected.y+projected.height,lidTop:lidTop,targetLid:picker.finalLidTop,targetSource:picker.finalLightSource,source:sourceOnStage,zoom:picker.zoom}))
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/deck-choices-"+size[0]+".png")
                const originalPreview=picker.previewSections,unitBefore=projected.unit
                mouseMove(stage,2,2);wait(250)
                picker.previewSections=fullSections
                tryVerify(()=>!projected.loading && projected.mainCount===60,10000)
                compare(projected.unit,unitBefore,"40 与 60 张卡组保持同样的单卡大小")
                verify(projected.y>=16 && projected.y<=30,"60 张投影接近顶部，仍保留小段边距："+projected.y)
                verify(projected.unit>closedUnits[size[0]],"开盖投影比合盖略大")
                if(captureDirectory)grabImage(ui.contentItem).save(captureDirectory+"/deck-choices-60-"+size[0]+".png")
                picker.previewSections=originalPreview
                tryVerify(()=>!projected.loading && projected.mainCount===originalPreview[0].cards.length,10000)
                const first=findChild(picker.contentItem,"practiceDeckChoice-0")
                const before=JSON.stringify(client.deckEditor.data)
                mouseMove(first,first.width/2,first.height/2);wait(250)
                verify(picker.previewFile.length>0);compare(JSON.stringify(item("homeDeckProjection").sections),JSON.stringify(client.previewDeck(picker.previewFile)))
                const tip=findChild(first,"deckCaseTooltip-0")
                tryCompare(tip,"visible",true)
                const top=first.mapToItem(tip.parent,first.width/2,0)
                verify(Math.abs(tip.y+tip.height+6-top.y)<2,"提示框贴紧实际屏幕上的卡盒")
                compare(JSON.stringify(client.deckEditor.data),before,"悬停只预览，不替换当前卡组")
                const previousY=grid.contentY
                mouseWheel(first,first.width/2,first.height/2,0,-120)
                verify(grid.changingPage,"换组需要短暂过渡，不能直接跳页")
                verify(grid.contentY>previousY,"新组就位，由上一组托住叠化背景")
                const oldPage=findChild(picker.contentItem,"previousDeckPage")
                verify(oldPage.visible);compare(oldPage.opacity,1);compare(oldPage.cards.length,5)
                verify(!first.enabled,"换组时不能误选正在消失的卡盒")
                tryVerify(()=>grid.opacity<0.95)
                tryVerify(()=>!grid.changingPage && grid.contentY>previousY)
                compare(grid.opacity,1)
                if(captureDirectory){wait(150);grabImage(ui.contentItem).save(captureDirectory+"/deck-colors-second-row-"+size[0]+".png")}
                mouseWheel(grid,grid.width/2,grid.height/2,0,120)
                tryVerify(()=>!grid.changingPage && grid.contentY<=grid.originY)
                // 边界不闪烁；连续滚轮合并到最后一组。
                mouseWheel(grid,grid.width/2,grid.height/2,0,120);verify(!grid.changingPage)
                mouseWheel(grid,grid.width/2,grid.height/2,0,-120)
                mouseWheel(grid,grid.width/2,grid.height/2,0,-120)
                tryVerify(()=>!grid.changingPage && Math.abs(grid.contentY-grid.originY-2*grid.cellHeight)<1)
                compare(grid.opacity,1)
                grid.positionViewAtBeginning()
            }
            picker.files=actualFiles;grid.positionViewAtBeginning();wait(50)
            const choice=findChild(picker.contentItem,"practiceDeckChoice-0"),chosen=picker.files[0].name
            verify(choice!==null);mouseClick(choice);tryCompare(picker,"visible",false)
            tryCompare(client.deckEditor,"title",chosen);tryCompare(box,"opening",0)
            compare(item("tabletopCameraRig").scale,1);compare(item("duelField").tiltDegrees,20);verify(prep.visible)
            compare(item("fieldStatusPanel").opacity,1)
            mouseClick(item("homeAccountLogin"));tryCompare(item("mycardDialog"),"opened",true)
            item("mycardDialog").close();tryCompare(item("mycardDialog"),"visible",false)
            mouseClick(match);tryCompare(item("mycardDialog"),"opened",true)
            item("mycardDialog").close()
            client.engine.stopPractice()
        }
    }
}
