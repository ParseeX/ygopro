#pragma once

#include "card_catalog.h"
#include "selection_session.h"
#include "duel_session.h"
#include <QObject>
#include <QUrl>

namespace ygo::quick {

class ClientController : public QObject {
    Q_OBJECT
    Q_PROPERTY(int cardCount READ cardCount NOTIFY catalogChanged)
    Q_PROPERTY(QString dataRoot READ dataRoot NOTIFY catalogChanged)
    Q_PROPERTY(QVariantMap assets READ assets NOTIFY catalogChanged)
    Q_PROPERTY(QString error READ error NOTIFY catalogChanged)
    Q_PROPERTY(QVariantMap detail READ detail NOTIFY detailChanged)
    Q_PROPERTY(QVariantMap scene READ scene NOTIFY sceneChanged)
    Q_PROPERTY(bool selecting READ selecting NOTIFY selectionChanged)
    Q_PROPERTY(bool canConfirm READ canConfirm NOTIFY selectionChanged)
    Q_PROPERTY(int selectedCount READ selectedCount NOTIFY selectionChanged)
    Q_PROPERTY(QVariantList selectedInstances READ selectedInstances NOTIFY selectionChanged)
    Q_PROPERTY(QString feedback READ feedback NOTIFY feedbackChanged)
    Q_PROPERTY(QObject* session READ session CONSTANT)
    Q_PROPERTY(bool liveMode READ liveMode NOTIFY sceneChanged)
public:
    explicit ClientController(QObject* parent = nullptr);
    QObject* session() { return &session_; }
    DuelSession& duelSession() { return session_; }
    bool liveMode() const { return liveMode_; }
    Q_INVOKABLE QVariantMap cardInfo(quint32 code) const { return catalog_.card(code); }
    Q_INVOKABLE bool loadData(const QUrl& directory);
    Q_INVOKABLE QVariantList search(const QString& text) const { return catalog_.search(text); }
    Q_INVOKABLE void inspectCode(quint32 code);
    Q_INVOKABLE void activateCard(int instance);
    Q_INVOKABLE void hoverCard(int instance);
    Q_INVOKABLE void beginSelection();
    Q_INVOKABLE bool confirmSelection();
    Q_INVOKABLE void cancelSelection();
    int cardCount() const { return catalog_.size(); }
    QString dataRoot() const { return root_; }
    QVariantMap assets() const { return {{"cover", catalog_.texture("cover.jpg")}, {"background", catalog_.texture("bg.jpg")}}; }
    QString error() const { return error_; }
    QVariantMap detail() const { return detail_; }
    QVariantMap scene() const;
    bool selecting() const { return selection_.active(); }
    bool canConfirm() const { return selection_.canConfirm(); }
    int selectedCount() const { return selection_.count(); }
    QVariantList selectedInstances() const;
    QString feedback() const { return feedback_; }
signals:
    void catalogChanged();
    void detailChanged();
    void sceneChanged();
    void selectionChanged();
    void feedbackChanged();
private:
    struct Instance { int id; quint32 code; bool known; bool faceDown; };
    void createPreview();
    QVariantMap present(const Instance& card) const;
    QVariantMap enrich(QVariantMap raw) const;
    void setFeedback(const QString& value);
    CardCatalog catalog_;
    QString root_, error_, feedback_;
    QVariantMap detail_;
    QHash<QString, QVector<Instance>> zones_;
    SelectionSession selection_;
    DuelSession session_;
    bool liveMode_ = false;
};

}
