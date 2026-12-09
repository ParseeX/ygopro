import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

AnimatedDialog {
    id: dialog
    objectName: "mycardDialog"
    property bool profileMode: false
    property bool awaitingLogin: false
    property bool avatarLookupEnabled:true
    readonly property bool showingHistory: profileMode && account.loggedIn
    function openProfile() {profileMode=true;open()}
    function openMatch() {profileMode=false;open()}
    title: showingHistory ? "最近战绩" : account.loggedIn ? "竞技匹配" : "登录 MyCard"
    width: Math.min(showingHistory?620:420,parent.width-32)
    height: Math.min(content.implicitHeight+header.implicitHeight+topPadding+bottomPadding,parent.height-24)
    padding:24;topPadding:showingHistory?12:20
    modal: true; closePolicy: Popup.NoAutoClose
    property var account: client.mycard
    onOpened: {
        awaitingLogin=!account.loggedIn
        if(awaitingLogin)username.forceActiveFocus()
        else if(profileMode){historyList.restoreY=-1;account.refreshHistory()}
    }
    onClosed: {password.clear();awaitingLogin=false}
    Connections {
        target:dialog.account
        function onChanged() {
            if(dialog.opened && dialog.awaitingLogin && dialog.account.loggedIn)dialog.close()
        }
        function onHistoryChanged() {
            if(!dialog.account.historyLoading && historyList.restoreY>=0)Qt.callLater(function(){
                if(historyList.restoreY<0)return
                historyList.contentY=Math.max(historyList.originY,Math.min(historyList.restoreY,historyList.originY+Math.max(0,historyList.contentHeight-historyList.height)))
                historyList.restoreY=-1
            })
        }
    }
    Connections {target:client.session;function onChanged(){if(client.session.joined && !client.session.practiceMode)dialog.close()}}
    header: Item {
        implicitHeight:dialog.showingHistory?60:80
        // 官方 MyCard 客户端 images/icon.ico：https://github.com/mycard/moecube
        Image {
            objectName: "mycardOfficialIcon"
            x:24;y:dialog.showingHistory?15:24;width:dialog.showingHistory?30:42;height:width
            source:"art/mycard-icon.png";sourceSize:Qt.size(84,84);fillMode:Image.PreserveAspectFit
        }
        Text {x:dialog.showingHistory?66:80;y:dialog.showingHistory?9:22;text:"MyCard";color:Theme.text;font.pixelSize:dialog.showingHistory?20:24;font.weight:Font.DemiBold}
        Text {objectName:"mycardSubtitle";x:dialog.showingHistory?67:81;y:dialog.showingHistory?35:53;text:dialog.showingHistory?"最近战绩":dialog.account.loggedIn?"竞技匹配":"账号登录";color:Theme.muted;font.pixelSize:12}
        RowLayout {
            visible:dialog.showingHistory;x:190;y:16;width:parent.width-x-24;spacing:8
            Item {Layout.fillWidth:true}
            AccountAvatar {Layout.preferredWidth:28;Layout.preferredHeight:28;accountName:dialog.account.username;lookupEnabled:dialog.avatarLookupEnabled && dialog.opened && dialog.showingHistory}
            Label {
                objectName:"mycardProfileName";text:dialog.account.username;textFormat:Text.PlainText;elide:Text.ElideRight
                Layout.maximumWidth:Math.max(30,parent.width-116);color:Theme.text;font.family:"Microsoft YaHei UI";font.pixelSize:14
            }
            HeaderIconButton {objectName:"mycardHeaderLogout";logout:true;text:"退出登录";enabled:!dialog.account.busy && !client.session.active;onClicked:{dialog.account.logout();dialog.close()}}
            HeaderIconButton {objectName:"mycardHeaderClose";text:"关闭";onClicked:dialog.close()}
        }
        Rectangle {x:24;y:parent.height-1;width:parent.width-48;height:1;color:Theme.borderSoft}
    }
    component HeaderIconButton: AbstractButton {
        id:button
        property bool logout:false
        implicitWidth:28;implicitHeight:28;hoverEnabled:true
        Accessible.name:text
        ToolTip.visible:hovered;ToolTip.text:text
        opacity:enabled?1:0.4
        background:Rectangle {radius:4;color:button.hovered?Theme.buttonHover:"transparent";border.color:button.activeFocus?Theme.own:"transparent"}
        contentItem:Canvas {
            onPaint: {
                const c=getContext("2d");c.reset();c.scale(width/28,height/28)
                c.strokeStyle=button.logout?Theme.opponent:Theme.secondary;c.lineWidth=1.6;c.lineCap="round";c.lineJoin="round"
                c.beginPath()
                if(button.logout){c.moveTo(12,6);c.lineTo(6,6);c.lineTo(6,22);c.lineTo(12,22);c.moveTo(11,14);c.lineTo(23,14);c.moveTo(19,10);c.lineTo(23,14);c.lineTo(19,18)}
                else{c.moveTo(9,9);c.lineTo(19,19);c.moveTo(19,9);c.lineTo(9,19)}
                c.stroke()
            }
        }
    }
    component AccountInput: TextField {
        implicitHeight:44
        leftPadding:13;rightPadding:13
        color:Theme.text;placeholderTextColor:Theme.disabledText
        selectionColor:Theme.own;selectedTextColor:Theme.primaryInk
        font.pixelSize:14
        background:Rectangle {
            radius:6;color:Theme.input
            border.color:parent.activeFocus?Theme.own:Theme.borderSoft
            border.width:parent.activeFocus?1.5:1
        }
    }
    ColumnLayout {
        id: content; width: parent.width; spacing: dialog.showingHistory?8:12
        Label {visible:!dialog.account.loggedIn;text:"用户名 / 邮箱";color:Theme.secondary;font.pixelSize:12}
        AccountInput {id:username;objectName:"mycardAccount";visible:!dialog.account.loggedIn;enabled:!dialog.account.busy;Layout.fillWidth:true;placeholderText:"输入 MyCard 账号";onAccepted:password.forceActiveFocus()}
        Label {visible:!dialog.account.loggedIn;text:"密码";color:Theme.secondary;font.pixelSize:12}
        AccountInput {id:password;objectName:"mycardPassword";visible:!dialog.account.loggedIn;enabled:!dialog.account.busy;Layout.fillWidth:true;echoMode:TextInput.Password;placeholderText:"输入密码";onAccepted:loginButton.clicked()}
        RowLayout {
            visible:dialog.account.loggedIn && !dialog.profileMode;Layout.fillWidth:true;spacing:12
            AccountAvatar {Layout.preferredWidth:48;Layout.preferredHeight:48;accountName:dialog.account.username;lookupEnabled:dialog.account.loggedIn && !dialog.profileMode}
            ColumnLayout {
                Layout.fillWidth:true;spacing:4
                Label {text:dialog.account.username;color:Theme.text;font.pixelSize:18;textFormat:Text.PlainText;Layout.fillWidth:true;elide:Text.ElideRight}
                Label {text:"已登录";color:Theme.own;font.pixelSize:12}
            }
        }
        Rectangle {
            visible:dialog.account.loggedIn && !dialog.profileMode;Layout.fillWidth:true;implicitHeight:62
            color:Theme.input;radius:6
            Column {
                x:14;y:10;width:parent.width-28;spacing:5
                Label {text:"当前卡组";color:Theme.muted;font.pixelSize:11}
                Label {text:client.deckEditor.title;color:Theme.text;textFormat:Text.PlainText;width:parent.width;elide:Text.ElideRight}
            }
        }
        RowLayout {
            visible:dialog.showingHistory;Layout.fillWidth:true;Layout.rightMargin:12;spacing:8
            Label {text:"时间";color:Theme.muted;Layout.preferredWidth:116}
            Label {text:"对手";color:Theme.muted;Layout.fillWidth:true}
            Label {text:"结果";color:Theme.muted;Layout.preferredWidth:42}
            Label {text:"D.P 变动";color:Theme.muted;Layout.preferredWidth:70;horizontalAlignment:Text.AlignRight}
        }
        ListView {
            id:historyList;objectName:"mycardHistoryList"
            visible:dialog.showingHistory;Layout.fillWidth:true
            Layout.preferredHeight:Math.max(80,Math.min(318,dialog.parent.height-220))
            clip:true;spacing:2;boundsBehavior:Flickable.StopAtBounds
            property real restoreY:-1
            function fetchMore() {
                if(!dialog.showingHistory || dialog.account.historyLoading || !dialog.account.historyHasMore)return
                restoreY=contentY;dialog.account.loadMoreHistory()
            }
            onMovementEnded:if(atYEnd)fetchMore()
            WheelHandler {
                target:null
                onWheel:event=>{
                    const delta=event.pixelDelta.y || event.angleDelta.y/120*90
                    historyList.contentY=Math.max(historyList.originY,Math.min(historyList.originY+Math.max(0,historyList.contentHeight-historyList.height),historyList.contentY-delta))
                    if(delta<0 && historyList.atYEnd)historyList.fetchMore()
                    event.accepted=true
                }
            }
            model:dialog.showingHistory?dialog.account.history:[]
            ScrollBar.vertical:ScrollBar {policy:ScrollBar.AsNeeded}
            delegate:Rectangle {
                required property var modelData
                width:historyList.width-12;height:30;radius:4;color:Theme.input
                RowLayout {
                    anchors.fill:parent;anchors.leftMargin:0;spacing:8
                    Label {text:modelData.time;color:Theme.secondary;font.pixelSize:11;Layout.preferredWidth:116}
                    Label {text:modelData.opponent;textFormat:Text.PlainText;color:Theme.text;font.pixelSize:13;Layout.fillWidth:true;elide:Text.ElideRight}
                    Label {text:modelData.result;color:modelData.result==="胜利"?Theme.own:modelData.result==="败北"?Theme.opponent:Theme.muted;font.pixelSize:13;Layout.preferredWidth:42}
                    Label {text:modelData.hasDelta?(modelData.delta>0?"+":"")+modelData.delta.toFixed(2):"—";color:modelData.delta>0?Theme.own:modelData.delta<0?Theme.opponent:Theme.secondary;font.pixelSize:13;font.family:"Microsoft YaHei UI";Layout.preferredWidth:70;horizontalAlignment:Text.AlignRight;rightPadding:6}
                }
            }
            Label {
                anchors.centerIn:parent;visible:historyList.count===0
                text:dialog.account.historyLoading?"正在加载…":dialog.account.historyError || "暂无对局记录"
                color:dialog.account.historyError?Theme.error:Theme.muted
            }
            UiButton {
                objectName:"mycardHistoryRetry";visible:historyList.count===0 && !!dialog.account.historyError && !dialog.account.historyLoading
                anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom
                text:"重试";onClicked:dialog.account.refreshHistory()
            }
        }
        RowLayout {
            objectName:"mycardHistoryLoadingRow"
            visible:dialog.showingHistory && historyList.count>0;Layout.fillWidth:true;Layout.preferredHeight:24;spacing:6
            Item {Layout.fillWidth:true}
            BusyIndicator {visible:dialog.account.historyLoading;running:visible;Layout.preferredWidth:18;Layout.preferredHeight:18}
            Label {objectName:"mycardHistoryProgress";visible:dialog.account.historyLoading || !dialog.account.historyHasMore;text:dialog.account.historyLoading?"正在加载更早战绩…":"已显示全部战绩";color:Theme.muted;font.pixelSize:12}
            AbstractButton {
                objectName:"mycardHistoryMore";visible:!dialog.account.historyLoading && dialog.account.historyHasMore
                text:dialog.account.historyError?"加载失败，点击重试":"加载更早战绩 ↓";hoverEnabled:true
                contentItem:Text {text:parent.text;color:parent.hovered?Theme.own:Theme.muted;font.pixelSize:12}
                onClicked:historyList.fetchMore()
            }
            Item {Layout.fillWidth:true}
        }
        Label {visible:!dialog.showingHistory && (!!dialog.account.error || dialog.account.busy);Layout.fillWidth:true;wrapMode:Text.Wrap;text:dialog.account.error || dialog.account.status;color:dialog.account.error?Theme.error:Theme.own;textFormat:Text.PlainText}
        UiButton {id:loginButton;objectName:"mycardLogin";visible:!dialog.account.loggedIn;text:dialog.account.busy?"正在登录…":"登录";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && username.text.trim().length>0 && password.text.length>0;onClicked:{if(enabled){dialog.awaitingLogin=true;dialog.account.login(username.text,password.text)}}}
        UiButton {objectName:"mycardStartMatch";visible:dialog.account.loggedIn && !dialog.profileMode && !dialog.account.matching;text:"开始竞技匹配";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.match(client.deckEditor.data)}
        UiButton {visible:!dialog.profileMode && dialog.account.matching;text:"取消匹配";Layout.fillWidth:true;onClicked:dialog.account.cancel()}
        RowLayout {
            visible:!dialog.showingHistory
            Layout.fillWidth:true
            UiButton {visible:dialog.account.loggedIn;text:"退出账号";enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.logout()}
            Item {Layout.fillWidth:true}
            UiButton {text:"关闭";onClicked:{if(dialog.account.busy)dialog.account.cancel();dialog.close()}}
        }
    }
}
