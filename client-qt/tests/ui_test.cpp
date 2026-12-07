#include "client_controller.h"
#include <QtQuickTest/quicktest.h>
#include <QQmlEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QSqlDatabase>
#include <QSqlQuery>
#include <QTemporaryDir>
#include <QImage>
#include <QDir>

class UiSetup : public QObject {
    Q_OBJECT
public slots:
    void applicationAvailable() {
        QQuickStyle::setStyle("Basic");
        {
            auto db = QSqlDatabase::addDatabase("QSQLITE", "ui-fixture");
            db.setDatabaseName(directory_.filePath("cards.cdb"));
            if(!db.open()) qFatal("Cannot create UI test fixture");
            QSqlQuery q(db);
            if(!q.exec("CREATE TABLE datas(id INTEGER,type INTEGER,atk INTEGER,def INTEGER,level INTEGER,race INTEGER,attribute INTEGER)")
               || !q.exec("CREATE TABLE texts(id INTEGER,name TEXT,desc TEXT)")) qFatal("Cannot create test schema");
            for(quint32 id : {89631139u, 10045474u, 14558127u, 46986414u, 23434538u, 83764718u, 53129443u}) {
                q.prepare("INSERT INTO datas VALUES(?,17,3000,2500,8,8192,16)");
                q.addBindValue(id);
                if(!q.exec()) qFatal("Cannot insert test card");
                q.prepare("INSERT INTO texts VALUES(?,?,?)");
                q.addBindValue(id);
                q.addBindValue(QStringLiteral("测试卡 %1").arg(id));
                q.addBindValue(QStringLiteral("只用于界面测试的卡片文本。"));
                if(!q.exec()) qFatal("Cannot insert test text");
            }
        }
        QSqlDatabase::removeDatabase("ui-fixture");
        // 使用独立测试图片验证实际 Image 加载，不依赖开发机 MyCard 安装。
        QDir(directory_.path()).mkpath("pics");
        QDir(directory_.path()).mkpath("textures");
        QImage artwork(177, 254, QImage::Format_RGB32);
        artwork.fill(QColor("#ad956c"));
        for(quint32 id : {89631139u, 10045474u, 14558127u, 46986414u, 23434538u, 83764718u, 53129443u})
            if(!artwork.save(directory_.filePath(QString("pics/%1.png").arg(id)))) qFatal("Cannot create test artwork");
        artwork.fill(QColor("#493222"));
        if(!artwork.save(directory_.filePath("textures/cover.jpg"))) qFatal("Cannot create test cover");
        if(!controller_.loadData(QUrl::fromLocalFile(directory_.path()))) qFatal("Cannot load test fixture");
    }
    void qmlEngineAvailable(QQmlEngine* engine) {
        engine->rootContext()->setContextProperty("client", &controller_);
    }
private:
    QTemporaryDir directory_;
    ygo::quick::ClientController controller_;
};

QUICK_TEST_MAIN_WITH_SETUP(quick_client_ui, UiSetup)
#include "ui_test.moc"
