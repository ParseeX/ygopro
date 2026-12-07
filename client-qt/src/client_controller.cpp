#include "client_controller.h"
#include <QDir>

namespace ygo::quick {

bool ClientController::loadData(const QUrl& directory) {
    root_ = QDir(directory.isLocalFile() ? directory.toLocalFile() : directory.toString()).absolutePath();
    const bool loaded = catalog_.load(root_, &error_);
    selection_.clear();
    zones_.clear();
    detail_.clear();
    if(loaded) {
        createPreview();
        detail_ = catalog_.card(10045474);
    }
    setFeedback(loaded ? QStringLiteral("示例场面已载入，可以查看卡片或体验选卡。") : error_);
    emit catalogChanged();
    emit detailChanged();
    emit sceneChanged();
    emit selectionChanged();
    return loaded;
}

void ClientController::createPreview() {
    // 固定的本地交互场景；不伪装为真实决斗，不提供联网响应。
    zones_["opponentGrave"] = {{101, 14558127, true, false}, {102, 83764718, true, false}, {103, 53129443, true, false}};
    zones_["opponentBanished"] = {{104, 23434538, true, false}, {105, 0, false, true}};
    zones_["ownBanished"] = {{106, 14558127, true, false}};
    zones_["ownGrave"] = {{107, 10045474, true, false}, {108, 83764718, true, false}, {109, 23434538, true, false}};
    zones_["opponentHand"] = {{1, 0, false, true}, {2, 0, false, true}, {3, 0, false, true}, {4, 0, false, true}};
    zones_["ownHand"] = {{11, 89631139, true, false}, {12, 89631139, true, false}, {13, 14558127, true, false},
                         {14, 10045474, true, false}, {15, 83764718, true, false}};
    zones_["opponentSpells"] = {{21, 0, true, false}, {22, 0, false, true}, {23, 0, true, false}, {24, 0, true, false}, {25, 0, true, false}};
    zones_["opponentMonsters"] = {{31, 0, true, false}, {32, 0, true, false}, {33, 46986414, true, false}, {34, 0, true, false}, {35, 0, true, false}};
    zones_["extraMonsters"] = {{36, 0, true, false}, {37, 0, true, false}};
    zones_["ownMonsters"] = {{41, 0, true, false}, {42, 89631139, true, false}, {43, 0, true, false}, {44, 0, true, false}, {45, 0, true, false}};
    zones_["ownSpells"] = {{51, 0, true, false}, {52, 0, true, false}, {53, 10045474, true, true}, {54, 0, true, false}, {55, 0, true, false}};
}

QVariantMap ClientController::present(const Instance& c) const {
    QVariantMap result;
    if(!c.known) {
        // 未公开身份在界面接口处就被移除，详情、卡图和辅助文本都不会收到卡号。
        result = {{"code", 0}, {"name", QStringLiteral("未公开卡片")}, {"kind", "hidden"},
                  {"text", QStringLiteral("这张卡的身份尚未公开。")}, {"image", ""}};
    } else if(c.code) {
        result = catalog_.card(c.code);
    } else {
        result = {{"code", 0}, {"name", ""}, {"kind", "empty"}, {"image", ""}};
    }
    result.insert("instance", c.id);
    result.insert("known", c.known);
    result.insert("faceDown", c.faceDown);
    result.insert("empty", c.known && !c.code);
    return result;
}

QVariantList ClientController::selectedInstances() const {
    QVariantList result;
    for(const auto& card : zones_.value("ownHand"))
        if(selection_.selected(card.id)) result.append(card.id);
    return result;
}

QVariantMap ClientController::scene() const {
    QVariantMap result;
    for(auto zone = zones_.cbegin(); zone != zones_.cend(); ++zone) {
        QVariantList cards;
        for(const auto& c : zone.value()) cards.append(present(c));
        result.insert(zone.key(), cards);
    }
    return result;
}

void ClientController::inspectCode(quint32 code) {
    detail_ = catalog_.card(code);
    emit detailChanged();
}

void ClientController::activateCard(int instance) {
    for(const auto& zone : zones_) {
        for(const auto& card : zone) {
            if(card.id != instance) continue;
            if(card.known && !card.code) return;
            detail_ = present(card);
            emit detailChanged();
            if(selecting()) {
                if(selection_.toggle(instance)) {
                    emit selectionChanged();
                    setFeedback(QStringLiteral("已选择 %1 / 2 张手牌。再次点击可取消选择。").arg(selectedCount()));
                } else if(instance >= 11 && instance <= 15) {
                    setFeedback(QStringLiteral("最多选择 2 张，请先取消一张已选卡。"));
                }
            }
            return;
        }
    }
}

void ClientController::beginSelection() {
    if(zones_.isEmpty()) return;
    std::vector<int> candidates;
    for(const auto& card : zones_.value("ownHand")) candidates.push_back(card.id);
    selection_.begin(std::move(candidates), 2, 2);
    emit selectionChanged();
    setFeedback(QStringLiteral("从我方手牌中选择 2 张卡。同名卡可以分别选择。"));
}

bool ClientController::confirmSelection() {
    const auto result = selection_.confirm();
    if(!result) return false;
    QStringList names;
    for(int id : *result)
        for(const auto& c : zones_.value("ownHand"))
            if(c.id == id) names.append(catalog_.card(c.code).value("name").toString());
    setFeedback(QStringLiteral("本地选卡已确认：%1。未发送对战操作。").arg(names.join(QStringLiteral("、"))));
    emit selectionChanged();
    return true;
}

void ClientController::cancelSelection() {
    selection_.clear();
    emit selectionChanged();
    setFeedback(QStringLiteral("已取消本次选择。"));
}

void ClientController::setFeedback(const QString& value) {
    feedback_ = value;
    emit feedbackChanged();
}

}
