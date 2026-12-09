import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Theme.js" as Theme

AnimatedDialog {
    id: dialog
    objectName: "mycardDialog"
    title: "MyCard · 竞技匹配"
    width: Math.min(440,parent.width-32)
    height: content.implicitHeight+90
    modal: true; closePolicy: Popup.NoAutoClose
    property var account: client.mycard
    Connections {target:client.session;function onChanged(){if(client.session.joined && !client.session.practiceMode)dialog.close()}}
    ColumnLayout {
        id: content; width: parent.width; spacing: 12
        Label {visible:dialog.account.loggedIn;text:dialog.account.username;color:Theme.own;font.pixelSize:20;textFormat:Text.PlainText}
        TextField {id:username;objectName:"mycardAccount";visible:!dialog.account.loggedIn;enabled:!dialog.account.busy;Layout.fillWidth:true;placeholderText:"MyCard 用户名 / 邮箱"}
        TextField {id:password;objectName:"mycardPassword";visible:!dialog.account.loggedIn;enabled:!dialog.account.busy;Layout.fillWidth:true;echoMode:TextInput.Password;placeholderText:"密码";onAccepted:loginButton.clicked()}
        Label {visible:!dialog.account.loggedIn;text:"密码仅用于本次登录，不保存到电脑。";color:Theme.muted;font.pixelSize:12}
        Label {visible:dialog.account.loggedIn;text:client.deckEditor.title;color:Theme.text;textFormat:Text.PlainText;Layout.fillWidth:true;elide:Text.ElideRight}
        Label {visible:!!dialog.account.error || dialog.account.busy;Layout.fillWidth:true;wrapMode:Text.Wrap;text:dialog.account.error || dialog.account.status;color:dialog.account.error?Theme.error:Theme.own;textFormat:Text.PlainText}
        RowLayout {
            Layout.fillWidth:true
            UiButton {id:loginButton;objectName:"mycardLogin";visible:!dialog.account.loggedIn;text:"登录";primary:true;enabled:!dialog.account.busy && username.text.trim().length>0 && password.text.length>0;onClicked:{if(enabled){dialog.account.login(username.text,password.text);password.clear()}}}
            UiButton {objectName:"mycardStartMatch";visible:dialog.account.loggedIn && !dialog.account.matching;text:"开始匹配";primary:true;enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.match(client.deckEditor.data)}
            UiButton {visible:dialog.account.matching;text:"取消匹配";onClicked:dialog.account.cancel()}
            Item {Layout.fillWidth:true}
            UiButton {visible:dialog.account.loggedIn;text:"退出账号";enabled:!dialog.account.busy && !client.session.active;onClicked:dialog.account.logout()}
            UiButton {text:"关闭";onClicked:{if(dialog.account.busy)dialog.account.cancel();password.clear();dialog.close()}}
        }
    }
}
