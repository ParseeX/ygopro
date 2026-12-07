import QtQuick
import QtTest
import "../../qml" as App

Item {
    width: 1
    height: 1
    App.Main { id: ui; width: 1100; height: 760 }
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
        function test_hiddenCardDetails() {
            mouseClick(item("card-105"))
            compare(client.detail.code, 0)
            compare(client.detail.image, "")
            compare(item("detailName").text, "未公开卡片")
        }
        function test_keyboardActivation() {
            const begin = item("beginSelectionButton")
            begin.forceActiveFocus()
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
            return [{tag: "minimum", w: 1100, h: 760}, {tag: "standard", w: 1440, h: 940}]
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
