#include "mycard_service.h"
#include <QtTest>
#include <QTcpServer>
#include <QSignalSpy>
#include <QJsonDocument>
using namespace ygo::quick;
class MyCardTest : public QObject {
    Q_OBJECT
private slots:
    void loginCancelAndJoin() {
        QTcpServer http,game;QVERIFY(http.listen(QHostAddress::LocalHost));QVERIFY(game.listen(QHostAddress::LocalHost));
        bool hold=true;int authCalls=0,matchCalls=0;QPointer<QTcpSocket> held;
        connect(&http,&QTcpServer::newConnection,this,[&]{
            auto* peer=http.nextPendingConnection();auto buffer=std::make_shared<QByteArray>();
            connect(peer,&QTcpSocket::disconnected,peer,&QObject::deleteLater);
            connect(peer,&QTcpSocket::readyRead,this,[&,peer,buffer]{
                *buffer+=peer->readAll();const int split=buffer->indexOf("\r\n\r\n");if(split<0)return;
                const auto header=buffer->left(split);int length=0;
                for(const auto& line:header.split('\n'))if(line.toLower().startsWith("content-length:"))length=line.mid(15).trimmed().toInt();
                if(buffer->size()<split+4+length)return;
                QJsonObject result;
                if(header.startsWith("POST /accounts/signin "))result={{"token","test-token"}};
                else if(header.startsWith("GET /accounts/authUser ")) {++authCalls;QVERIFY(header.contains("Bearer test-token"));result={{"username","tester"},{"u16Secret",1234}};}
                else if(header.startsWith("POST /ygopro/match?")) {
                    ++matchCalls;QVERIFY(header.contains("arena=athletic"));QVERIFY(header.contains("Basic "+QByteArray("tester:1234").toBase64()));
                    if(hold){held=peer;return;}
                    result={{"address","127.0.0.1"},{"port",game.serverPort()},{"password","fixture-room"}};
                } else QFAIL("Unexpected endpoint");
                const auto body=QJsonDocument(result).toJson(QJsonDocument::Compact);
                peer->write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\nContent-Length: "+QByteArray::number(body.size())+"\r\n\r\n"+body);peer->disconnectFromHost();
            });
        });
        DuelSession session;MyCardService account(session,nullptr,QUrl(QString("http://127.0.0.1:%1/").arg(http.serverPort())));
        account.login("tester","fixture-password");QTRY_VERIFY(account.loggedIn());QVERIFY(!account.busy());QCOMPARE(account.username(),QString("tester"));
        DeckList deck;for(int i=0;i<40;++i)deck.zones[0].append(14558127);
        QVERIFY(account.match(deck.data()));QTRY_COMPARE(matchCalls,1);QVERIFY(account.matching());account.cancel();QVERIFY(!account.matching());QTRY_VERIFY(held.isNull() || held->state()==QAbstractSocket::UnconnectedState);QVERIFY(!session.active());
        hold=false;QSignalSpy sent(&session,&DuelSession::packetSent);
        QVERIFY(account.match(deck.data()));QTRY_VERIFY(game.hasPendingConnections());auto* peer=game.nextPendingConnection();
        peer->write(wire::packet(0x12,QByteArray(20,'\0'))+wire::packet(0x13,QByteArray(1,'\0')));
        QTRY_VERIFY(session.joined());QTRY_VERIFY(!session.submittedDeck()["main"].toList().isEmpty());
        QCOMPARE(session.submittedDeck(),deck.data());QVERIFY(!account.matching());QCOMPARE(authCalls,3);
        QVERIFY(std::any_of(sent.begin(),sent.end(),[](const auto& row){return row[0].toInt()==0x22;}));
        session.leave();account.logout();QVERIFY(!account.loggedIn());
    }
};
QTEST_GUILESS_MAIN(MyCardTest)
#include "mycard_test.moc"
