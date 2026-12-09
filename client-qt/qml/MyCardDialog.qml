import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

AnimatedDialog {
    id: dialog
    objectName: "mycardDialog"
    property bool profileMode: false
    property bool awaitingLogin: false
    readonly property bool showingHistory: profileMode && account.loggedIn
    function openProfile() {profileMode=true;open()}
    function openMatch() {profileMode=false;open()}
    title: showingHistory ? "最近对局" : account.loggedIn ? "竞技匹配" : "登录 MyCard"
    width: Math.min(showingHistory?620:420,parent.width-32)
    height: Math.min(content.implicitHeight+124,parent.height-24)
    padding:24;topPadding:20
    modal: true; closePolicy: Popup.NoAutoClose
    property var account: client.mycard
    onOpened: {
        awaitingLogin=!account.loggedIn
        if(awaitingLogin)username.forceActiveFocus()
        else if(profileMode)account.refreshHistory()
    }
    onClosed: {password.clear();awaitingLogin=false}
    Connections {
        target:dialog.account
        function onChanged() {
            if(dialog.opened && dialog.awaitingLogin && dialog.account.loggedIn)dialog.close()
        }
    }
    Connections {target:client.session;function onChanged(){if(client.session.joined && !client.session.practiceMode)dialog.close()}}
    header: Item {
        implicitHeight:80
        // 官方 MyCard 客户端 images/icon.ico：https://github.com/mycard/moecube
        Image {
            objectName: "mycardOfficialIcon"
            x:24;y:24;width:42;height:42
            source:"art/mycard-icon.png";sourceSize:Qt.size(84,84);fillMode:Image.PreserveAspectFit
        }
        Text {x:80;y:22;text:"MyCard";color:Theme.text;font.pixelSize:24;font.weight:Font.DemiBold}
        Text {x:81;y:53;text:dialog.showingHistory?dialog.account.username:dialog.account.loggedIn?"竞技匹配":"账号登录";textFormat:Text.PlainText;color:Theme.muted;font.pixelSize:12}
        Rectangle {x:24;y:79;width:parent.width-48;height:1;color:Theme.borderSoft}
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
        id: content; width: parent.width; spacing: 12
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
            visible:dialog.showingHistory;Layout.fillWidth:true
            Label {text:"最近 10 场";color:Theme.text;font.pixelSize:16;Layout.fillWidth:true}
            UiButton {objectName:"mycardHistoryRefresh";text:"刷新";enabled:!dialog.account.historyLoading;onClicked:dialog.account.refreshHistory()}
        }
        RowLayout {
            visible:dialog.showingHistory;Layout.fillWidth:true;spacing:8
            Label {text:"时间";color:Theme.muted;Layout.preferredWidth:116}
            Label {text:"对手";color:Theme.muted;Layout.fillWidth:true}
            Label {text:"结果";color:Theme.muted;Layout.preferredWidth:42}
            Label {text:"D.P 变动";color:Theme.muted;Layout.preferredWidth:70;horizontalAlignment:Text.AlignRight}
        }
        ListView {
            id:historyList;objectName:"mycardHistoryList"
            visible:dialog.showingHistory;Layout.fillWidth:true
            Layout.preferredHeight:Math.max(80,Math.min(300,dialog.parent.height-280))
            clip:true;spacing:4;boundsBehavior:Flickable.StopAtBounds
            model:dialog.showingHistory?dialog.account.history:[]
            ScrollBar.vertical:ScrollBar {policy:ScrollBar.AsNeeded}
            delegate:Rectangle {
                required property var modelData
                width:historyList.width-12;height:48;radius:5;color:Theme.input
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
        }
        Label {visible:!dialog.showingHistory && (!!dialog.account.error || dialog.account.busy);Layout.fillWidth:true;wrapMode:Text.Wrap;text:dialog.account.error || dialog.account.status;color:dialog.account.error?Theme.error:Theme.own;textFormat:Text.PlainText}
        UiButton {id:loginButton;objectName:"mycardLogin";visible:!dialog.account.loggedIn;text:dialog.account.busy?"正在登录…":"登录";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && username.text.trim().length>0 && password.text.length>0;onClicked:{if(enabled){dialog.awaitingLogin=true;dialog.account.login(username.text,password.text);password.clear()}}}
        UiButton {objectName:"mycardStartMatch";visible:dialog.account.loggedIn && !dialog.profileMode && !dialog.account.matching;text:"开始竞技匹配";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.match(client.deckEditor.data)}
        UiButton {visible:!dialog.profileMode && dialog.account.matching;text:"取消匹配";Layout.fillWidth:true;onClicked:dialog.account.cancel()}
        RowLayout {
            Layout.fillWidth:true
            UiButton {visible:dialog.account.loggedIn;text:"退出账号";enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.logout()}
            Item {Layout.fillWidth:true}
            UiButton {text:"关闭";onClicked:{if(dialog.account.busy)dialog.account.cancel();dialog.close()}}
        }
    }
}
