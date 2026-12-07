import QtQuick
import QtTest
import "../../qml" as App

Item {
    width: 1
    height: 1
    App.Main { id: ui; width: 1100; height: 760 }
    Component { id: responseComponent; App.ResponseDialog {} }
    QtObject {
        id: testSession
        property var request: ({})
        property string error: ""
        property int answeredSerial: -1
        property var answeredChoices: []
        function answer(serial, values) { answeredSerial = serial; answeredChoices = values.slice(); request = ({}); return true }
        function cancelRequest(serial) { answeredSerial = serial; answeredChoices = []; request = ({}) }
    }
    TestCase {
        name: "QuickClientInteraction"
        when: windowShown && ui.visible
        function item(name) {
            let found = findChild(ui.contentItem, name)
            if(!found) found = findChild(ui, name)
            if(!found) {
                const dialog = findChild(ui, "cardSearchDialog")
                if(dialog) found = findChild(dialog.contentItem, name)
            }
            verify(found !== null, "找不到界面对象：" + name)
            return found
        }
        function init() {
            client.cancelSelection()
            ui.width = 1100
            ui.height = 760
            waitForRendering(ui.contentItem)
        }
        function test_pointerSelectionAndConfirmation() {
            mouseClick(item("beginSelectionButton"))
            compare(client.selecting, true)
            compare(item("confirmSelectionButton").enabled, false)
            mouseClick(item("card-11"))
            compare(client.selectedCount, 1)
            compare(client.detail.code, 89631139)
            waitForRendering(ui.contentItem)
            mouseClick(item("card-12"))
            compare(client.selectedCount, 2)
            compare(client.detail.code, 89631139)
            waitForRendering(ui.contentItem)
            compare(item("confirmSelectionButton").enabled, true)
            mouseClick(item("confirmSelectionButton"))
            compare(client.selecting, false)
            verify(client.feedback.indexOf("测试卡 89631139、测试卡 89631139") >= 0, client.feedback)
        }
        function test_serverResponseSelectionAndReplacement() {
            const dialog = createTemporaryObject(responseComponent, ui.contentItem, {session: testSession})
            verify(dialog !== null)
            testSession.request = {serial: 41, title: "选择服务器选项", min: 1, max: 2, mode: "cards", options: [
                {label: "第一张", code: 89631139}, {label: "第二张", code: 14558127}, {label: "第三张", code: 46986414}
            ]}
            tryCompare(dialog, "opened", true)
            const confirm = findChild(dialog.contentItem, "sendResponseButton")
            verify(!confirm.enabled)
            const third = findChild(dialog.contentItem, "responseOption-2")
            const first = findChild(dialog.contentItem, "responseOption-0")
            verify(third !== null && first !== null)
            mouseClick(third); mouseClick(first)
            compare(dialog.selected, [2, 0])
            mouseClick(confirm)
            compare(testSession.answeredSerial, 41)
            compare(testSession.answeredChoices, [2, 0])
            tryCompare(dialog, "opened", false)
            testSession.request = {serial: 42, title: "新的选择", min: 1, max: 1, options: [{label: "新选项", code: 0}]}
            tryCompare(dialog, "opened", true)
            compare(dialog.selected.length, 0)
            compare(dialog.requestSerial, 42)
            testSession.request = ({})
            tryCompare(dialog, "opened", false)
        }
        function test_hiddenCardDetails() {
            mouseClick(item("card-105"))
            compare(client.detail.code, 0)
            compare(client.detail.image, "")
            compare(item("detailName").text, "未公开卡片")
        }
        function test_keyboardActivation() {
            ui.requestActivate()
            tryCompare(ui, "active", true)
            const begin = item("beginSelectionButton")
            begin.forceActiveFocus()
            tryCompare(begin, "activeFocus", true)
            keyClick(Qt.Key_Space)
            compare(client.selecting, true)
        }
        function test_searchAndInspect() {
            mouseClick(item("searchButton"))
            const dialog = item("cardSearchDialog")
            tryCompare(dialog, "opened", true)
            const input = item("cardSearchInput")
            input.text = "89631139"
            compare(dialog.matches.length, 1)
            waitForRendering(ui.contentItem)
            mouseClick(item("search-result-89631139"))
            tryCompare(dialog, "opened", false)
            compare(client.detail.code, 89631139)
        }
        function test_layout_data() {
            return [{tag: "minimum", w: 1100, h: 760}, {tag: "standard", w: 1440, h: 940},
                    {tag: "maximized", w: 2560, h: 1360}, {tag: "wide", w: 1920, h: 800}]
        }
        function test_cardAspect_data() { return test_layout_data() }
        function test_cardAspect(data) {
            ui.width = data.w
            ui.height = data.h
            waitForRendering(ui.contentItem)
            for(const id of [11, 33, 42, 53, 101, 105]) {
                const card = item("card-" + id)
                verify(Math.abs(card.width / card.height - 177 / 254) < 0.001,
                       "卡片 " + id + " 在 " + data.tag + " 下比例错误：" + card.width + "×" + card.height)
            }
        }
        function test_artworkAndPerspective() {
            for(const id of [11, 33, 42, 53, 101, 105])
                tryCompare(item("card-" + id), "artworkReady", true)
            const plane = item("duelPlane")
            const tl = plane.mapToItem(ui.contentItem, 0, 0)
            const tr = plane.mapToItem(ui.contentItem, plane.width, 0)
            const bl = plane.mapToItem(ui.contentItem, 0, plane.height)
            const br = plane.mapToItem(ui.contentItem, plane.width, plane.height)
            const farNearRatio = (tr.x - tl.x) / (br.x - bl.x)
            verify(farNearRatio > 0.75 && farNearRatio < 0.85, "保留温和透视，避免场地两侧过度内收")
            verify(tl.y < bl.y && tl.x > bl.x && tr.x < br.x)
            // 必须能点击投影后的卡面，不能只画出倾斜效果。
            mouseClick(item("card-33"))
            compare(client.detail.code, 46986414)
            mouseClick(item("card-53"))
            compare(client.detail.code, 10045474)
        }
        function test_layout(data) {
            ui.width = data.w
            ui.height = data.h
            waitForRendering(ui.contentItem)
            const leftTop = item("opponentGravePanel")
            const leftBottom = item("opponentBanishedPanel")
            const rightTop = item("ownBanishedPanel")
            const rightBottom = item("ownGravePanel")
            const hand = item("ownHandRow")
            const info = item("cardInformationPanel")
            const lt = leftTop.mapToItem(ui.contentItem, 0, 0)
            const lb = leftBottom.mapToItem(ui.contentItem, 0, 0)
            const rt = rightTop.mapToItem(ui.contentItem, 0, 0)
            const rb = rightBottom.mapToItem(ui.contentItem, 0, 0)
            const hp = hand.mapToItem(ui.contentItem, 0, 0)
            const ip = info.mapToItem(ui.contentItem, 0, 0)
            verify(lt.y + leftTop.height <= lb.y)
            verify(rt.y + rightTop.height <= rb.y)
            verify(lt.x + leftTop.width < hp.x)
            verify(hp.x + hand.width < rt.x)
            verify(hand.width > 500)
            verify(lb.y + leftBottom.height < ip.y)
            verify(rb.y + rightBottom.height < ip.y)
            for(const object of [leftTop, leftBottom, rightTop, rightBottom, info]) {
                const p = object.mapToItem(ui.contentItem, 0, 0)
                verify(p.x >= 0 && p.y >= 0)
                verify(p.x + object.width <= ui.width)
                verify(p.y + object.height <= ui.height)
            }
        }
    }
}
