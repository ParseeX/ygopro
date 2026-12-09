#include "duel_session.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
namespace ygo::quick {
// 录像状态不经过网络输入请求，所有交互响应已由后台规则引擎重放。
bool DuelSession::loadReplay(const QByteArray& cache) {
    if(active_)return false;
    try {
        if(cache.size()>64*1024*1024)throw wire::Error("录像缓存过大");
        wire::Reader r(cache);if(r.take(6)!="YQRP1\n")throw wire::Error("录像缓存格式错误");
        const auto metadata=QJsonDocument::fromJson(r.take(int(r.u32()))).object();const auto names=metadata["players"].toArray();
        if(names.size()!=2)throw wire::Error("录像玩家信息无效");
        QVector<QList<QByteArray>> steps;DuelState validation;validation.cardType=cardType;int frames=0;
        while(r.left()) {
            const auto bytes=r.take(int(r.u32()));if(bytes.isEmpty() || ++frames>200000)throw wire::Error("录像事件数量无效");
            validation.apply(bytes);
            if(quint8(bytes[0])!=6 || steps.isEmpty())steps.append(QList<QByteArray>{});
            steps.last().append(bytes);
        }
        if(steps.isEmpty() || quint8(steps[0][0][0])!=4)throw wire::Error("录像缺少初始场面");
        replaySteps_=std::move(steps);names_[0]=names[0].toString();names_[1]=names[1].toString();
        active_=true;joined_=inDuel_=host_=ready_=siding_=false;seat_=7;roomMode_=0;gameNumber_=1;
        matchWins_[0]=matchWins_[1]=matchDraws_=0;timeLimit_=0;timePlayer_=-1;timeLeft_[0]=timeLeft_[1]=0;clockTimer_.stop();
        replayMode_=true;replayPlaying_=false;replayPerspective_=0;replayPosition_=0;state_={};state_.cardType=cardType;
        lifeChangeMessage_=lifeChangePlayer_=0;
        pendingOverlayMoves_.clear();presentationTimer_.stop();pendingPresentation_.clear();clearRequest();
        error_.clear();messages_.clear();chatMessages_.clear();chatEntries_.clear();waiting_=false;status_=QStringLiteral("录像回放");eventText_.clear();
        emit replayReset();stepReplay();emit changed();return true;
    } catch(const std::exception& e){error_=QString::fromUtf8(e.what());emit changed();return false;}
}
void DuelSession::setReplaySpeed(double speed) {
    if(speed!=0.5 && speed!=1 && speed!=2 && speed!=4)return;
    replaySpeed_=speed;emit changed();
}
void DuelSession::playReplay(bool playing) {
    if(!replayMode_)return;
    if(playing && replayPosition_>=replayLength())seekReplay(1);
    replayPlaying_=playing && replayPosition_<replayLength();
    if(replayPlaying_)replayTimer_.start(1);else replayTimer_.stop();
    emit changed();
}
void DuelSession::stepReplay() {
    if(!replayMode_)return;
    replayTimer_.stop();
    if(replayPosition_>=replayLength()){playReplay(false);return;}
    int duration=160;
    try {
        const auto& step=replaySteps_[replayPosition_++];
        const auto before=state_;
        for(const auto& message:step) {
            state_.apply(message);state_.perspectivePlayer=replayPerspective_;
        }
        const auto& message=step.first();const int kind=quint8(message[0]);
        if(kind==91 || kind==92 || kind==94 || kind==100){lifeChangeMessage_=kind;lifeChangePlayer_=quint8(message[1]);}
        if(kind==4)lifeChangeMessage_=0;
        updateEvent(message);playMessageSound(message);emit stateChanged();
        if(kind!=6)for(const auto& value:visualEvents(message,before)) {
                auto event=value.toMap();event["duration"]=qMax(1,int(event.value("duration").toInt()/replaySpeed_));
                if(event.contains("delay"))event["delay"]=int(event["delay"].toInt()/replaySpeed_);
                duration=qMax(duration,event["duration"].toInt()+event.value("delay").toInt());emit animationRequested(event);
        }
        emit changed();
        if(replayPlaying_)replayTimer_.start(duration);
    } catch(const std::exception& e){replayPlaying_=false;error_=QString::fromUtf8(e.what());emit changed();}
}
void DuelSession::seekReplay(int position) {
    if(!replayMode_)return;
    playReplay(false);position=qBound(1,position,replayLength());
    state_={};state_.cardType=cardType;pendingOverlayMoves_.clear();eventText_.clear();lifeChangeMessage_=0;emit replayReset();
    for(int i=0;i<position;++i)for(const auto& message:replaySteps_[i])state_.apply(message);
    state_.perspectivePlayer=replayPerspective_;replayPosition_=position;
    emit stateChanged();emit changed();
}
void DuelSession::swapReplayView() {
    if(!replayMode_)return;
    replayPerspective_^=1;seekReplay(replayPosition_);
}
}
