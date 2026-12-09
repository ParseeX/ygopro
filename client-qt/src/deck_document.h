#pragma once
#include <QObject>
#include <QUrl>
#include <QVariantMap>
#include <functional>

namespace ygo::quick {
struct DeckList {
    QVector<quint32> zones[3];
    QVariantMap data() const;
    static bool fromData(const QVariantMap& data, DeckList& result, QString& error);
    static bool read(const QUrl& file, DeckList& result, QString& error);
    bool write(const QUrl& file, QString& error) const;
    QString validate(const DeckList* original=nullptr) const;
};

class DeckDocument : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList sections READ sections NOTIFY changed)
    Q_PROPERTY(QVariantMap data READ data NOTIFY changed)
    Q_PROPERTY(QString title READ title NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)
    Q_PROPERTY(bool dirty READ dirty NOTIFY changed)
    Q_PROPERTY(bool siding READ siding NOTIFY changed)
    Q_PROPERTY(bool sideValid READ sideValid NOTIFY changed)
    Q_PROPERTY(QString sideHint READ sideHint NOTIFY changed)
    Q_PROPERTY(QUrl file READ file NOTIFY changed)
public:
    explicit DeckDocument(QObject* parent=nullptr):QObject(parent){}
    std::function<QVariantMap(quint32)> cardInfo;
    Q_INVOKABLE bool open(const QUrl& file);
    Q_INVOKABLE bool save(const QUrl& file);
    Q_INVOKABLE void clear();
    Q_INVOKABLE bool add(quint32 code, int zone=-1);
    Q_INVOKABLE bool remove(int zone, int index);
    Q_INVOKABLE bool move(int from, int index, int to, int before=-1);
    Q_INVOKABLE void sort();
    Q_INVOKABLE void resetSide();
    void beginSide(const DeckList& deck);
    void endSide();
    QVariantList sections() const;
    QVariantMap data() const {return deck_.data();}
    QString title() const;
    QString error() const {return error_;}
    bool dirty() const {return dirty_;}
    bool siding() const {return siding_;}
    bool sideValid() const {return siding_ && deck_.validate(&baseline_).isEmpty();}
    QString sideHint() const {return siding_?deck_.validate(&baseline_):QString();}
    QUrl file() const {return file_;}
signals:
    void changed();
private:
    bool accepts(quint32 code,int zone) const;
    void edited();
    DeckList deck_,baseline_,draft_;
    QUrl draftFile_;
    bool draftDirty_=false;
    QString error_;
    QUrl file_;
    bool dirty_=false,siding_=false;
};
}
