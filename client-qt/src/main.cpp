#include "client_controller.h"
#include <QCommandLineParser>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>
#include <QImage>
#include <cstdio>
#include <cstring>

int main(int argc, char* argv[]) {
    // 截图或显卡兼容性诊断时可选择软件渲染；正常启动仍使用 Qt 默认后端。
    for(int i = 1; i < argc; ++i)
        if(std::strcmp(argv[i], "--software") == 0) qputenv("QT_QUICK_BACKEND", "software");
    qInstallMessageHandler([](QtMsgType, const QMessageLogContext&, const QString& message) {
        const auto utf8 = message.toUtf8();
        std::fprintf(stderr, "%s\n", utf8.constData());
        std::fflush(stderr);
    });
    QGuiApplication app(argc, argv);
    QCoreApplication::setApplicationName("YGOProQuick");
    QCoreApplication::setOrganizationName("YGOPro");
    QQuickStyle::setStyle("Basic");
    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("YGOPro Qt Quick 客户端 · 第一阶段交互验证"));
    parser.addHelpOption();
    parser.addOptions({{{"d", "data-root"}, QStringLiteral("包含 cards.cdb 的 YGOPro 资源目录"), "directory"},
                       {"smoke-test", QStringLiteral("载入窗口并执行本地交互检查后退出")},
                       {"software", QStringLiteral("使用软件渲染兼容模式")},
                       {"capture", QStringLiteral("保存窗口截图，仅供本地验证"), "path"},
                       {"window-size", QStringLiteral("初始窗口大小，如 1280x800"), "size"}});
    parser.process(app);
    QString root = parser.value("data-root");
    if(root.isEmpty()) {
        QString databaseOnly;
        QDir candidate(QCoreApplication::applicationDirPath());
        do {
            if(candidate.exists("cards.cdb")) {
                if(databaseOnly.isEmpty()) databaseOnly = candidate.absolutePath();
                if(candidate.exists("pics")) { root = candidate.absolutePath(); break; }
            }
        } while(candidate.cdUp());
        // 开发仓库通常只有卡库；优先发现本机 MyCard 的完整资源，不复制或修改安装目录。
        const auto roaming = qEnvironmentVariable("APPDATA");
        const QDir mycard(QDir(roaming).filePath("MyCardLibrary/ygopro"));
        if(root.isEmpty() && !roaming.isEmpty() && mycard.exists("cards.cdb") && mycard.exists("pics"))
            root = mycard.absolutePath();
        if(root.isEmpty()) root = databaseOnly.isEmpty() ? QDir::currentPath() : databaseOnly;
    }
    ygo::quick::ClientController controller;
    controller.loadData(QUrl::fromLocalFile(root));
    QQmlApplicationEngine engine;
    bool qmlWarning = false;
    QObject::connect(&engine, &QQmlEngine::warnings, &app, [&qmlWarning](const QList<QQmlError>&) { qmlWarning = true; });
    engine.rootContext()->setContextProperty("client", &controller);
    engine.loadFromModule("YGOPro.Client", "Main");
    if(engine.rootObjects().isEmpty()) return 1;
    auto window = qobject_cast<QQuickWindow*>(engine.rootObjects().first());
    if(!window) return 1;
    if(parser.isSet("window-size")) {
        const auto dimensions = parser.value("window-size").split('x');
        if(dimensions.size() == 2) window->resize(dimensions[0].toInt(), dimensions[1].toInt());
    }
    if(parser.isSet("smoke-test")) {
        QTimer::singleShot(1200, &app, [&] {
            bool ok = controller.cardCount() > 0 && !qmlWarning;
            controller.beginSelection();
            ok &= !controller.canConfirm();
            controller.activateCard(11);
            controller.activateCard(12);
            ok &= controller.selectedCount() == 2 && controller.canConfirm();
            ok &= controller.confirmSelection() && !controller.selecting();
            controller.activateCard(105);
            ok &= controller.detail().value("code").toUInt() == 0 && controller.detail().value("image").toString().isEmpty();
            controller.inspectCode(10045474);
            QTimer::singleShot(300, &app, [&, ok] {
                bool captureOk = true;
                if(parser.isSet("capture")) {
                    const auto capture = window->grabWindow();
                    captureOk = !capture.isNull() && capture.save(parser.value("capture"));
                }
                qInfo("Qt Quick smoke test: %s; cards=%d", (ok && !qmlWarning && captureOk) ? "PASS" : "FAIL", controller.cardCount());
                app.exit(ok && !qmlWarning && captureOk ? 0 : 2);
            });
        });
    }
    return app.exec();
}
