import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

AnimatedDialog {
    id: dialog
    objectName: "mycardDialog"
    title: account.loggedIn ? "竞技匹配" : "登录 MyCard"
    width: Math.min(420,parent.width-32)
    height: content.implicitHeight+124
    padding:24;topPadding:20
    modal: true; closePolicy: Popup.NoAutoClose
    property var account: client.mycard
    onOpened: if(!account.loggedIn)username.forceActiveFocus()
    onClosed: password.clear()
    Connections {target:client.session;function onChanged(){if(client.session.joined && !client.session.practiceMode)dialog.close()}}
    header: Item {
        implicitHeight:80
        Rectangle {
            x:24;y:24;width:42;height:42;radius:10;color:Theme.own
            Text {anchors.centerIn:parent;text:"M";font.pixelSize:25;font.weight:Font.Bold;color:Theme.primaryInk}
        }
        Text {x:80;y:22;text:"MyCard";color:Theme.text;font.pixelSize:24;font.weight:Font.DemiBold}
        Text {x:81;y:53;text:dialog.account.loggedIn?"竞技匹配":"账号登录";color:Theme.muted;font.pixelSize:12}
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
            visible:dialog.account.loggedIn;Layout.fillWidth:true;spacing:12
            AccountAvatar {Layout.preferredWidth:48;Layout.preferredHeight:48;accountName:dialog.account.username;lookupEnabled:dialog.account.loggedIn}
            ColumnLayout {
                Layout.fillWidth:true;spacing:4
                Label {text:dialog.account.username;color:Theme.text;font.pixelSize:18;textFormat:Text.PlainText;Layout.fillWidth:true;elide:Text.ElideRight}
                Label {text:"已登录";color:Theme.own;font.pixelSize:12}
            }
        }
        Rectangle {
            visible:dialog.account.loggedIn;Layout.fillWidth:true;implicitHeight:62
            color:Theme.input;radius:6
            Column {
                x:14;y:10;width:parent.width-28;spacing:5
                Label {text:"当前卡组";color:Theme.muted;font.pixelSize:11}
                Label {text:client.deckEditor.title;color:Theme.text;textFormat:Text.PlainText;width:parent.width;elide:Text.ElideRight}
            }
        }
        Label {visible:!!dialog.account.error || dialog.account.busy;Layout.fillWidth:true;wrapMode:Text.Wrap;text:dialog.account.error || dialog.account.status;color:dialog.account.error?Theme.error:Theme.own;textFormat:Text.PlainText}
        UiButton {id:loginButton;objectName:"mycardLogin";visible:!dialog.account.loggedIn;text:dialog.account.busy?"正在登录…":"登录";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && username.text.trim().length>0 && password.text.length>0;onClicked:{if(enabled){dialog.account.login(username.text,password.text);password.clear()}}}
        UiButton {objectName:"mycardStartMatch";visible:dialog.account.loggedIn && !dialog.account.matching;text:"开始竞技匹配";primary:true;Layout.fillWidth:true;implicitHeight:42;enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.match(client.deckEditor.data)}
        UiButton {visible:dialog.account.matching;text:"取消匹配";Layout.fillWidth:true;onClicked:dialog.account.cancel()}
        RowLayout {
            Layout.fillWidth:true
            Label {visible:!dialog.account.loggedIn;text:"不在本机保存密码";color:Theme.muted;font.pixelSize:11}
            UiButton {visible:dialog.account.loggedIn;text:"退出账号";enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.logout()}
            Item {Layout.fillWidth:true}
            UiButton {text:"关闭";onClicked:{if(dialog.account.busy)dialog.account.cancel();dialog.close()}}
        }
    }
}
