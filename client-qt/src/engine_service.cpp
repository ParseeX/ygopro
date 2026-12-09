#include "engine_service.h"
#include <QCoreApplication>
#include <QFile>
#include <QDir>
#include <QFileInfo>
#include <QNetworkInterface>
#ifdef Q_OS_WIN
#include <qt_windows.h>
#endif
namespace ygo::quick {
EngineService::EngineService(DuelSession& session,QObject* parent):QObject(parent),session_(session) {
#ifdef Q_OS_WIN
    process_.setCreateProcessArgumentsModifier([](QProcess::CreateProcessArguments* args){args->flags|=CREATE_NO_WINDOW;});
#endif
    deadline_.setSingleShot(true);
    connect(&deadline_,&QTimer::timeout,this,[this]{error_=QStringLiteral("引擎处理超时，请检查录像与本地脚本版本是否匹配。");process_.kill();});
    connect(&process_,&QProcess::readyReadStandardError,this,[this]{stderr_+=process_.readAllStandardError();if(stderr_.size()>8192)stderr_=stderr_.right(8192);});
    connect(&process_,&QProcess::readyReadStandardOutput,this,[this]{
        stdout_+=process_.readAllStandardOutput();if(stdout_.size()>1024)stdout_=stdout_.right(1024);
        if(!replayJob_ && !ready_ && (stdout_.contains("READY\n") || stdout_.contains("READY\r\n"))) {
            ready_=true;busy_=false;hosting_=true;deadline_.stop();status_=QStringLiteral("本机房间端口 %1").arg(port_);
            QStringList addresses;
            for(const auto& address:QNetworkInterface::allAddresses())
                if(address.protocol()==QAbstractSocket::IPv4Protocol && !address.isLoopback())addresses.append(address.toString()+":"+QString::number(port_));
            if(!addresses.isEmpty())status_+=QStringLiteral("；其他设备连接 ")+addresses.join(" / ");
            const bool joined=session_.createRoom("127.0.0.1",port_,nickname_,room_,password_,settings_);password_.clear();
            if(!joined){error_=session_.error();process_.closeWriteChannel();}emit changed();
        }
    });
    connect(&process_,&QProcess::errorOccurred,this,[this](QProcess::ProcessError error){
        if(error==QProcess::FailedToStart){deadline_.stop();busy_=hosting_=false;password_.clear();error_=QStringLiteral("无法启动本机引擎，请确认 YGOProEngine.exe 与客户端放在同一目录。");emit changed();}
    });
    connect(&process_,qOverload<int,QProcess::ExitStatus>(&QProcess::finished),this,[this](int code,QProcess::ExitStatus exit){
        deadline_.stop();busy_=false;
        if(cancelled_){hosting_=ready_=false;error_.clear();emit changed();return;}
        if(replayJob_ && code==0 && exit==QProcess::NormalExit) {
            QFile file(work_.filePath("playback.bin"));
            if(!file.open(QIODevice::ReadOnly) || file.size()>64*1024*1024 || !session_.loadReplay(file.readAll()))error_=session_.error().isEmpty()?QStringLiteral("录像缓存读取失败"):session_.error();
            else status_=QStringLiteral("录像已载入");
        } else if(error_.isEmpty() && (code!=0 || exit!=QProcess::NormalExit)) {
            const auto detail=QString::fromUtf8(stderr_).trimmed();
            error_=replayJob_ ? QStringLiteral("无法还原这份录像，请核对卡库和脚本版本。\n")+detail : detail;
        }
        if(error_.isEmpty() && exit==QProcess::CrashExit)error_=QStringLiteral("本机引擎意外停止");
        hosting_=false;ready_=false;password_.clear();emit changed();
    });
    connect(&session_,&DuelSession::changed,this,[this]{if(hosting_ && !session_.active()){process_.closeWriteChannel();hosting_=false;emit changed();}});
}
EngineService::~EngineService(){QObject::disconnect(&process_,nullptr,this,nullptr);process_.closeWriteChannel();if(!process_.waitForFinished(500)){process_.kill();process_.waitForFinished(500);}}
void EngineService::launch(const QStringList& arguments) {
    error_.clear();stdout_.clear();stderr_.clear();ready_=false;cancelled_=false;busy_=true;
    process_.setProgram(QDir(QCoreApplication::applicationDirPath()).filePath("YGOProEngine.exe"));
    process_.setArguments(QStringList{"--data",root_}+arguments);
    process_.setWorkingDirectory(work_.path());process_.start();deadline_.start(replayJob_?60000:15000);emit changed();
}
bool EngineService::openReplay(const QUrl& file) {
    if(session_.active() || busy_ || process_.state()!=QProcess::NotRunning)return false;
    if(!file.isLocalFile() || !work_.isValid() || root_.isEmpty())return false;
    replayJob_=true;status_=QStringLiteral("正在还原录像…");launch({"--replay",file.toLocalFile(),"--output",work_.filePath("playback.bin")});return true;
}
bool EngineService::hostRoom(int port,const QString& nickname,const QString& room,const QString& password,const QVariantMap& settings) {
    if(session_.active() || busy_ || process_.state()!=QProcess::NotRunning)return false;
    try {if(port<1 || port>65535 || nickname.trimmed().isEmpty() || !work_.isValid() || root_.isEmpty())throw wire::Error("本机建房参数无效");wire::utf16(nickname,20);wire::utf16(room,20);wire::utf16(password,20);}
    catch(const std::exception& e){error_=QString::fromUtf8(e.what());emit changed();return false;}
    replayJob_=false;port_=port;nickname_=nickname;room_=room;password_=password;settings_=settings;
    status_=QStringLiteral("正在启动本机房间…");launch({"--host",QString::number(port),"--work",work_.path()});return true;
}
void EngineService::cancel(){cancelled_=true;deadline_.stop();if(hosting_)session_.leave();replayJob_=false;process_.kill();busy_=hosting_=false;status_=QStringLiteral("已取消");emit changed();}
}
