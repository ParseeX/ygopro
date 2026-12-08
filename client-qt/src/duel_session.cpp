#include "duel_session.h"
#include <QFile>
#include <QTextStream>
#include <QUrl>
#include <QSet>
#include <QRegularExpression>

namespace ygo::quick {
using wire::Reader;
using wire::Error;
namespace {
// 原版 strings.conf 使用 %ls。按顺序替换字符串占位符，不把卡名当成格式串。
QString formatQuestion(const QString& pattern, const QStringList& values) {
    QString result; int at=0;
    static const QRegularExpression placeholder(QStringLiteral("%ls|%[du]"));
    for(const auto& value:values) {
        const auto match=placeholder.match(pattern,at);
        if(!match.hasMatch()) break;
        result+=pattern.mid(at,match.capturedStart()-at)+value; at=int(match.capturedEnd());
    }
    return result+pattern.mid(at);
}
int locationString(int location,int sequence) {
    if(location==8) return sequence<5?1003:sequence==5?1008:1009;
    for(int i=0;i<8;++i) if(location==(1<<i)) return 1000+i;
    return 0;
}
}
DuelSession::DuelSession(QObject* parent):QObject(parent) {
    timeout_.setSingleShot(true); timeout_.setInterval(10000);
    socket_.setReadBufferSize(131074);
    connect(&timeout_,&QTimer::timeout,this,[this]{fail(QStringLiteral("连接或入房超时"));});
    connect(&socket_,&QTcpSocket::connected,this,[this]{
        try {
            QByteArray external(4,'\0'); external+=wire::utf16(address_,int(address_.size())+1);
            send(0x17,external);
            send(0x10,wire::utf16(nickname_,20));
            QByteArray join; wire::u16(join,quint16(version_)); join.append(6,'\0'); join+=wire::utf16(password_,20);
            password_.clear(); send(0x12,join);
            status_=QStringLiteral("已连接，正在加入房间"); emit changed();
        } catch(const Error& e) { fail(QString::fromUtf8(e.what())); }
    });
    connect(&socket_,&QTcpSocket::readyRead,this,&DuelSession::receive);
    connect(&socket_,&QTcpSocket::errorOccurred,this,[this](QAbstractSocket::SocketError){
        if(active_) fail(QStringLiteral("连接失败：%1").arg(socket_.errorString()));
    });
    connect(&socket_,&QTcpSocket::disconnected,this,[this]{
        timeout_.stop(); active_=joined_=inDuel_=ready_=false; password_.clear(); clearRequest();
        if(error_.isEmpty()) status_=QStringLiteral("连接已断开");
        emit changed();
    });
}
DuelSession::~DuelSession() {
    // socket_ 最后析构；先停掉回调，避免断线信号访问已析构的 request_ 等成员。
    timeout_.stop();
    QObject::disconnect(&socket_,nullptr,this,nullptr);
    socket_.abort();
}
void DuelSession::setChainMode(int mode) {
    if(mode<0 || mode>3 || mode==chainMode_) return;
    chainMode_=mode;emit changed();
}
bool DuelSession::join(const QString& address,int port,const QString& nickname,const QString& password,bool spectate,int version) {
    if(active_) return false;
    try {
        if(address.trimmed().isEmpty() || address.size()>255 || address.contains(QChar(0)) || port<1 || port>65535 || version<1 || version>65535)
            throw Error("服务器地址、端口或协议版本无效");
        if(nickname.trimmed().isEmpty()) throw Error("请输入昵称");
        wire::utf16(nickname,20); wire::utf16(password,20);
    } catch(const Error& e) { error_=QString::fromUtf8(e.what()); emit changed(); return false; }
    socket_.abort(); incoming_.clear(); state_=DuelState{}; clearRequest(); messages_.clear(); chatMessages_.clear(); lastPrompt_.clear();
    eventText_.clear();selectionHint_.clear();summoning_=false;chainCode_=0;
    for(int i=0;i<4;++i) {names_[i].clear(); readiness_[i]=false;}
    address_=address.trimmed(); nickname_=nickname; password_=password; version_=version;
    active_=true; joined_=inDuel_=host_=ready_=deckSent_=false; seat_=7; watchers_=0; wantObserver_=spectate;
    error_.clear(); status_=QStringLiteral("正在连接");
    timeout_.start(); socket_.connectToHost(address_,quint16(port)); emit stateChanged(); emit changed(); return true;
}
void DuelSession::send(quint8 op,const QByteArray& body) {
    if(socket_.state()!=QAbstractSocket::ConnectedState) return;
    const auto bytes=wire::packet(op,body);
    if(socket_.write(bytes)!=bytes.size()) {fail(QStringLiteral("发送失败")); return;}
    // 不向调试接口暴露入房参数和可能含认证信息的昵称。
    if(op!=0x10 && op!=0x12) emit packetSent(op,body);
}
void DuelSession::leave() {
    active_=false; send(0x13); socket_.flush(); socket_.disconnectFromHost(); timeout_.stop();
    joined_=inDuel_=ready_=false; password_.clear(); clearRequest(); status_=QStringLiteral("已离开房间"); emit changed();
}
bool DuelSession::sendChat(const QString& message) {
    if(!active_ || !joined_ || message.trimmed().isEmpty() || message.size()>255 || message.contains(QChar(0))) return false;
    // 原版 CTOS_CHAT：UTF-16LE 文本和一个结尾空字符；显示等待服务器回送。
    send(0x16,wire::utf16(message,int(message.size())+1));
    return active_;
}
void DuelSession::fail(const QString& message) {
    error_=message; status_=QStringLiteral("连接已停止"); active_=joined_=inDuel_=ready_=false;
    password_.clear(); timeout_.stop(); clearRequest(); socket_.abort(); emit changed();
}
void DuelSession::log(const QString& message) { messages_.append(message); while(messages_.size()>100) messages_.removeFirst(); }
void DuelSession::receive() {
    incoming_+=socket_.readAll();
    try {
        while(active_ && incoming_.size()>=2) {
            const auto size=qFromLittleEndian<quint16>(incoming_.constData());
            if(!size) throw Error("收到空网络帧");
            if(incoming_.size()<size+2) break;
            const auto data=incoming_.mid(2,size); incoming_.remove(0,size+2);
            handle(quint8(data[0]),data.mid(1));
        }
        if(incoming_.size()>65537) throw Error("网络缓冲区超过限制");
    } catch(const Error& e) {fail(QString::fromUtf8(e.what()));}
}
QVariantList DuelSession::players() const {
    QVariantList result;
    for(int i=0;i<(roomMode_==2?4:2);++i) result.append(QVariantMap{{"name",names_[i]},{"ready",readiness_[i]},{"seat",i},{"self",seat_==i}});
    return result;
}
QVariantMap DuelSession::info() const {
    auto data=state_.info();
    // 先后攻会交换 core 玩家编号；房间昵称仍按入房座位排列。
    // 观战 MSG_START 的 0x10/0x11 已将场面转为房间 0 号玩家的视角。
    const int ownSeat=seat_==1?1:0;
    data.insert("ownName",names_[ownSeat]); data.insert("opponentName",names_[ownSeat^1]);
    data.insert("watchers",watchers_); return data;
}
void DuelSession::setObserver(bool value) {if(joined_&&!inDuel_) send(value?0x21:0x20);}
void DuelSession::setReady(bool value) {
    if(!joined_||inDuel_||observer()) return;
    if(value&&!deckSent_) {error_=QStringLiteral("请先选择并提交卡组"); emit changed(); return;}
    send(value?0x22:0x23);
}
void DuelSession::startDuel() {if(joined_&&host_&&!inDuel_&&readiness_[0]&&readiness_[1]) send(0x25);}
bool DuelSession::submitDeck(const QUrl& url) {
    if(!joined_||inDuel_||observer()||ready_) return false;
    QFile file(url.isLocalFile()?url.toLocalFile():url.toString());
    if(!file.open(QIODevice::ReadOnly|QIODevice::Text)||file.size()>65536) {error_=QStringLiteral("无法读取卡组文件"); emit changed(); return false;}
    QVector<quint32> main,extra,side; QVector<quint32>* list=&main;
    QTextStream stream(&file);
    while(!stream.atEnd()) {
        const auto line=stream.readLine().trimmed();
        if(line=="#main") list=&main; else if(line=="#extra") list=&extra; else if(line=="!side") list=&side;
        else if(!line.isEmpty()&&!line.startsWith('#')) {bool ok; auto id=line.toUInt(&ok); if(!ok||!id) {error_=QStringLiteral("卡组包含无效卡号"); emit changed(); return false;} list->append(id);}
    }
    if(main.size()>60||extra.size()>15||side.size()>15||main.isEmpty()) {error_=QStringLiteral("卡组数量超出范围"); emit changed(); return false;}
    QByteArray data; wire::u32(data,quint32(main.size()+extra.size())); wire::u32(data,quint32(side.size()));
    for(const auto& cards:{main,extra,side}) for(auto id:cards) wire::u32(data,id);
    send(2,data); deckSent_=true; error_.clear(); log(QStringLiteral("已提交卡组：主卡组 %1 / 额外 %2 / 副卡组 %3").arg(main.size()).arg(extra.size()).arg(side.size())); emit changed(); return true;
}
void DuelSession::handle(quint8 op,const QByteArray& body) {
    Reader r(body);
    switch(op) {
    case 0x12: {
        r.u32(); r.u8(); roomMode_=r.u8(); r.skip(14); r.end();
        if(roomMode_==2) throw Error("当前接入版本暂不支持双打房间");
        joined_=true; timeout_.stop(); status_=QStringLiteral("已加入房间");
        if(wantObserver_) send(0x21);
        break;
    }
    case 0x13: {int type=r.u8(); r.end(); seat_=type&15; host_=(type&0xf0)!=0; ready_=false; break;}
    case 0x20: {auto n=wire::text(r.take(40)); int seat=r.u8(); r.end(); if(seat>=4) throw Error("房间座位无效"); names_[seat]=n; break;}
    case 0x21: {
        int value=r.u8(); r.end(); int seat=value>>4,change=value&15;
        if(seat>=4) throw Error("房间座位无效");
        if(change==9||change==10) {readiness_[seat]=change==9; if(seat==seat_) ready_=change==9;}
        else if(change==8||change==11) {names_[seat].clear(); readiness_[seat]=false;}
        else if(change<4) {names_[change]=names_[seat]; names_[seat].clear(); readiness_[seat]=false;}
        break;
    }
    case 0x22: watchers_=r.u16(); r.end(); break;
    case 0x15: r.end(); inDuel_=true; ready_=false; status_=observer()?QStringLiteral("正在观战"):QStringLiteral("对战进行中"); clearRequest(); break;
    case 0x16: r.end(); inDuel_=false; status_=QStringLiteral("对局已结束"); clearRequest(); break;
    case 0x18: {int player=r.u8(); r.u8(); r.u16(); r.end(); if(!observer()&&player==state_.perspectivePlayer) send(0x15); break;}
    case 0x19: {
        const int player=r.u16();
        // 开局后聊天使用 core 编号；昵称仍按房间座位保存，需还原先后攻交换。
        const int authorSeat=player<2&&state_.started ? player^state_.perspectivePlayer^(seat_==1?1:0) : player;
        const auto author=authorSeat<4&&!names_[authorSeat].isEmpty()?names_[authorSeat]:player<8?QStringLiteral("观战者"):QStringLiteral("系统");
        chatMessages_.append(QStringLiteral("%1：%2").arg(author,wire::text(r.take(r.left()))));
        while(chatMessages_.size()>100) chatMessages_.removeFirst();
        break;
    }
    case 0x02: {
        int kind=r.u8(); r.skip(3); auto value=r.u32(); r.end();
        if(kind==4) {fail(QStringLiteral("服务器要求协议版本 0x%1，请核对客户端版本后重新连接").arg(value,4,16,QChar('0')));return;}
        if(kind==1) {fail(QStringLiteral("服务器拒绝入房（错误 %1）").arg(value));return;}
        error_=QStringLiteral("服务器校验失败：类型 %1，代码 %2").arg(kind).arg(value); ready_=false; break;
    }
    case 3: case 4: {
        r.end(); clearRequest(); responseOpcode_=op; requestMessage_=0;
        QVariantList options;
        if(op==3) for(int i=1;i<=3;++i) options.append(option(QStringList{QStringLiteral("剪刀"),QStringLiteral("石头"),QStringLiteral("布")}[i-1],QByteArray(1,char(i))));
        else {options.append(option(QStringLiteral("先攻"),QByteArray(1,1)));options.append(option(QStringLiteral("后攻"),QByteArray(1,0)));}
        publishRequest(op==3?QStringLiteral("选择猜拳"):QStringLiteral("选择先后攻"),options); break;
    }
    case 1: {
        if(body.isEmpty()) throw Error("决斗消息为空");
        const int msg=quint8(body[0]);
        if(msg==1) { if(lastPrompt_.isEmpty()) throw Error("无法恢复服务器重试请求"); prompt(lastPrompt_); log(QStringLiteral("服务器拒绝了上次响应，请重新选择")); }
        else if(!prompt(body)) {
            const auto before=state_;
            try {state_.apply(body);} catch(const Error& e) {throw Error(QString("决斗消息 %1：%2").arg(msg).arg(QString::fromUtf8(e.what())).toUtf8().constData());}
            updateEvent(body);
            emit stateChanged();
            for(const auto& event:visualEvents(body,before)) emit animationRequested(event.toMap());
        }
        break;
    }
    case 7: fail(QStringLiteral("已进入换备；当前版本尚未接入换备，请使用旧客户端完成比赛")); return;
    case 8: status_=QStringLiteral("等待对方换备"); break;
    case 5: r.skip(2); r.end(); break;
    case 6: case 0x11: case 0x14: case 0x17: case 0x30: break;
    case 9: r.skip(12); r.end(); break;
    default: throw Error("收到未知服务器消息，连接已停止");
    }
    emit changed();
}
QString DuelSession::name(quint32 code) const {return cardName?cardName(code):QString::number(code);}
QString DuelSession::desc(quint32 code) const {return description?description(code):QStringLiteral("选项 %1").arg(code);}
QVariantList DuelSession::visualEvents(const QByteArray& message,const DuelState& before) const {
    Reader r(message);const int msg=r.u8();QVariantList events;
    const auto location=[this](int p,int l,int s,int pos) {
        return QVariantMap{{"player",p^state_.perspectivePlayer},{"location",l},{"sequence",s},{"position",pos}};
    };
    // 动画只使用已校验场面中的卡号；不直接把网络负载的卡号交给界面。
    const auto cardAt=[](const DuelState& state,int p,int l,int s,int pos) {
        return l?state.card(state.instanceAt(p,l,s,(l&0x80)?pos:0)):QVariantMap{};
    };
    if(msg==50) {
        r.u32();int p=r.u8(),l=r.u8(),s=r.u8(),pos=r.u8();
        int np=r.u8(),nl=r.u8(),ns=r.u8(),npos=r.u8();
        if(l && nl) {
            auto source=location(p,l,s,pos);
            if(l==2) source.insert("count",before.scene().value(p==state_.perspectivePlayer?"ownHand":"opponentHand").toList().size());
            events.append(QVariantMap{{"kind","move"},{"from",source},{"to",location(np,nl,ns,npos)},
                {"card",cardAt(state_,np,nl,ns,npos)},{"fromCard",cardAt(before,p,l,s,pos)}});
        }
    } else if(msg==90) {
        int p=r.u8(),count=r.u8();const bool own=p==state_.perspectivePlayer;
        const int first=before.scene().value(own?"ownHand":"opponentHand").toList().size();
        for(int i=0;i<count;++i) events.append(QVariantMap{{"kind","move"},{"from",location(p,1,0,8)},{"to",location(p,2,first+i,1)},
            {"card",cardAt(state_,p,2,first+i,0)},{"fromCard",QVariantMap{{"code",0},{"known",false}}}});
    } else if(msg==53) {
        r.u32();int p=r.u8(),l=r.u8(),s=r.u8(),pos=r.u8(),npos=r.u8();
        events.append(QVariantMap{{"kind","position"},{"from",location(p,l,s,pos)},{"to",location(p,l,s,npos)},
            {"card",cardAt(state_,p,l,s,npos)},{"fromCard",cardAt(before,p,l,s,pos)}});
    } else if(msg==41 || msg==40) {
        const auto info=state_.info();
        events.append(QVariantMap{{"kind","banner"},{"text",msg==41?info.value("phaseName").toString():QStringLiteral("第 %1 回合").arg(state_.turn)}});
    } else if(msg==110) {
        int p=r.u8(),l=r.u8(),s=r.u8(),pos=r.u8();int tp=r.u8(),tl=r.u8(),ts=r.u8(),tpos=r.u8();
        events.append(QVariantMap{{"kind","attack"},{"from",location(p,l,s,pos)},
            {"to",tl?location(tp,tl,ts,tpos):location(p^1,2,0,0)}});
    }
    return events;
}
void DuelSession::updateEvent(const QByteArray& message) {
    Reader r(message);const int msg=r.u8();
    if(msg==4 || msg==40) {eventText_.clear();selectionHint_.clear();summoning_=false;}
    if(msg==2) {
        const int type=r.u8();r.u8();const auto id=r.u32();
        if(type==1) eventText_=desc(id);
        else if(type==3) selectionHint_=desc(id);
        else if(type==2) log(desc(id));
    } else if(msg==53 || msg==54 || msg==55) eventText_=desc(1600+msg-53);
    else if(msg==60 || msg==62 || msg==64) {
        eventText_=formatQuestion(desc(1603+msg-60),{name(r.u32())});summoning_=true;
    } else if(msg==61 || msg==63 || msg==65) {
        eventText_=desc(1604+msg-61);summoning_=false;
    } else if(msg==70) chainCode_=r.u32();
    else if(msg==71) eventText_=formatQuestion(desc(1609),{name(chainCode_)});
    else if(msg==74 || msg==41 || msg==5) summoning_=false;
    else if(msg==90 || msg==91 || msg==92) {
        const bool opponent=r.u8()!=state_.perspectivePlayer;
        const auto value=msg==90?r.u8():r.u32();
        eventText_=formatQuestion(desc((msg==90?1611:msg==91?1613:1615)+opponent),{QString::number(value)});
    } else if(msg==110) {
        QStringList names;
        for(int i=0;i<2;++i) {
            int p=r.u8(),l=r.u8(),s=r.u8();r.u8();
            names.append(l?name(state_.card(state_.instanceAt(p,l,s)).value("code").toUInt()):QString());
        }
        eventText_=formatQuestion(desc(names[1].isEmpty()?1620:1619),names);
    } else if(msg==112) eventText_=QStringLiteral("伤害步骤开始");
    else if(msg==113) eventText_=QStringLiteral("伤害步骤结束");
}
void DuelSession::clearRequest() {request_.clear();responses_.clear();++serial_;emit requestChanged();}
QVariantMap DuelSession::option(const QString& label,const QByteArray& response,quint32 code,quint32 descriptionId) {
    const int index=int(responses_.size());
    responses_.append(response); return {{"index",index},{"label",label},{"code",code & 0x7fffffff},{"description",descriptionId?desc(descriptionId):QString()}};
}
QVariantMap DuelSession::located(QVariantMap item,int p,int l,int s,int sub) const {
    item.insert("player",p);item.insert("relativePlayer",p^state_.perspectivePlayer);
    item.insert("location",l);item.insert("sequence",s);item.insert("sub",sub);
    item.insert("instance",state_.instanceAt(p,l,s,sub));
    return item;
}
void DuelSession::publishRequest(QString title,QVariantList options,int min,int max,bool cancel,QString mode) {
    if(min<0||max<min||max>255||min>options.size()) throw Error("服务器选择范围无效");
    if(!selectionHint_.isEmpty() && (requestMessage_==14 || requestMessage_==15 || requestMessage_==20 || requestMessage_==23 || requestMessage_==26)) {
        title=selectionHint_+"\n"+title;selectionHint_.clear();
    }
    request_={{"serial",serial_},{"message",requestMessage_},{"title",title},{"options",options},{"min",min},{"max",max},{"cancelable",cancel},{"mode",mode}};
    emit requestChanged();
}
bool DuelSession::prompt(const QByteArray& body) {
    const int msg=quint8(body[0]);
    if(!((msg>=10&&msg<=26)||msg==132||(msg>=140&&msg<=143))) return false;
    if(observer()) throw Error("观战连接收到了需要对战玩家响应的请求");
    clearRequest(); responseOpcode_=1; requestMessage_=msg; lastPrompt_=body;
    Reader r(body); r.u8();
    const int sumMode=msg==23?r.u8():0;
    const int selectingPlayer=r.u8();
    if(selectingPlayer>1) throw Error("选择玩家无效");
    QVariantList options;
    if(msg==10||msg==11) {
        const QStringList labels=msg==11?QStringList{QStringLiteral("通常召唤"),QStringLiteral("特殊召唤"),QStringLiteral("改变表示"),QStringLiteral("盖放怪兽"),QStringLiteral("盖放魔陷"),QStringLiteral("发动效果")}:QStringList{QStringLiteral("发动效果"),QStringLiteral("攻击")};
        for(int group=0;group<labels.size();++group) {
            int n=r.u8();
            for(int i=0;i<n;++i) {
                const auto rawCode=r.u32();auto code=rawCode&0x7fffffff; int p=r.u8(),l=r.u8(),s=r.u8();
                quint32 d=0;
                if((msg==11&&group==5)||(msg==10&&group==0)) d=r.u32();
                if(msg==10&&group==1) r.u8();
                auto item=located(option(labels[group]+QStringLiteral(" · ")+name(code),wire::integer((i<<16)|group),code,d),p,l,s);
                item.insert("action",labels[group]);
                item.insert("operationEffect",((msg==11&&group==5)||(msg==10&&group==0)) && (rawCode&0x80000000)!=0);
                options.append(item);
            }
        }
        if(r.u8()) {auto item=option(msg==11?QStringLiteral("进入战斗阶段"):QStringLiteral("进入主要阶段 2"),wire::integer(msg==11?6:2));item.insert("phase",msg==11?8:256);options.append(item);}
        if(r.u8()) {auto item=option(QStringLiteral("结束回合"),wire::integer(msg==11?7:3));item.insert("phase",512);options.append(item);}
        if(msg==11&&r.u8()) options.append(option(QStringLiteral("整理手牌"),wire::integer(8)));
        publishRequest(QStringLiteral("请选择操作"),options);
    } else if(msg==12||msg==13) {
        quint32 code=0,d;int location=0,sequence=0;
        if(msg==12) {code=r.u32();r.u8();location=r.u8();sequence=r.u8();r.u8();}
        d=r.u32(); options.append(option(QStringLiteral("是"),wire::integer(1)));options.append(option(QStringLiteral("否"),wire::integer(0)));
        QString title;
        if(msg==13) title=desc(d);
        else if(d==0 || d==221) {
            const int locationId=locationString(location,sequence);
            title=formatQuestion(desc(d?d:200),{locationId?desc(locationId):QStringLiteral("未知区域"),name(code)});
            if(d==221) title+="\n"+desc(223);
            if(!eventText_.isEmpty()) title=eventText_+"\n"+title;
        } else title=formatQuestion(desc(d),{name(code)});
        publishRequest(title,options);
    } else if(msg==14||msg==143) {
        int n=r.u8(); for(int i=0;i<n;++i) {auto d=r.u32();options.append(option(msg==14?desc(d):QString::number(d),wire::integer(i)));}
        publishRequest(msg==14?QStringLiteral("选择效果或选项"):QStringLiteral("选择数值"),options);
    } else if(msg==15) {
        bool cancel=r.u8()!=0; int min=r.u8(),max=r.u8(),n=r.u8();
        for(int i=0;i<n;++i) {auto code=r.u32();int p=r.u8(),l=r.u8(),s=r.u8();int sub=r.u8(); options.append(located(option(code?name(code):QStringLiteral("未公开卡片"),QByteArray(1,char(i)),code),p,l,s,sub));}
        publishRequest(QStringLiteral("选择 %1–%2 张卡").arg(min).arg(max),options,min,max,cancel,"cards");
    } else if(msg==16) {
        int n=r.u8(),specount=r.u8();r.skip(8);bool forced=false;
        for(int i=0;i<n;++i) {
            int flag=r.u8();forced|=r.u8()!=0;auto code=r.u32();int p=r.u8(),l=r.u8(),s=r.u8(),sub=r.u8();auto d=r.u32();
            auto item=located(option(QStringLiteral("发动 · ")+name(code),wire::integer(i),code,d),p,l,s,sub);
            item.insert("action",flag&2?QStringLiteral("重置"):flag&1?QStringLiteral("适用效果"):QStringLiteral("发动效果"));
            item.insert("operationEffect",(flag&1)!=0);
            options.append(item);
        }
        if(!forced) {auto decline=option(QStringLiteral("不连锁"),wire::integer(-1));decline.insert("decline",true);options.append(decline);}
        // 沿用原版 specount 判定；诱发与强制效果始终交给玩家选择。
        const bool skip=specount!=0x7f && !forced && ((summoning_ && n==0)
            || ((chainMode_==1 || ((n==0 || specount==0) && chainMode_!=2)) && (n==0 || chainMode_!=3)));
        if(skip) {r.end();send(1,wire::integer(-1));clearRequest();return true;}
        QString title=forced?QStringLiteral("请选择必须发动的效果"):n==0?QStringLiteral("此时没有可以发动的效果，是否要确认场上的情况？")
            :specount==0x7f?desc(222)+"\n"+desc(223):QStringLiteral("是否要进行连锁？");
        if(n && !eventText_.isEmpty()) title=eventText_+"\n"+title;
        publishRequest(title,options);
    } else if(msg==18||msg==24) {
        int count=r.u8();auto allowed=~r.u32();
        for(int bit=0;bit<32;++bit) if(allowed&(quint32(1)<<bit)) {
            int p=(bit/16)^selectingPlayer,l=(bit%16<8)?4:8,s=bit%8; if((l==4&&s>=7)) continue;
            QByteArray response;wire::u8(response,p);wire::u8(response,l);wire::u8(response,s);
            options.append(located(option(QStringLiteral("%1 · %2 %3").arg(p==state_.perspectivePlayer?QStringLiteral("我方"):QStringLiteral("对方"),l==4?QStringLiteral("怪兽区"):QStringLiteral("魔陷区")).arg(s+1),response),p,l,s));
        }
        publishRequest(QStringLiteral("选择场地区域"),options,count?count:1,count?count:1,count==0,"places");
    } else if(msg==19) {
        auto code=r.u32();int positions=r.u8();
        const QStringList labels={QStringLiteral("表侧攻击"),QStringLiteral("里侧攻击"),QStringLiteral("表侧守备"),QStringLiteral("里侧守备")};
        for(int i=0;i<4;++i) if(positions&(1<<i)) options.append(option(labels[i],wire::integer(1<<i),code));
        publishRequest(name(code)+QStringLiteral("：选择表示形式"),options);
    } else if(msg==20) {
        bool cancel=r.u8()!=0;int min=r.u8(),max=r.u8(),n=r.u8();
        for(int i=0;i<n;++i) {
            auto code=r.u32();int p=r.u8(),l=r.u8(),s=r.u8(),value=r.u8();
            auto item=option(name(code)+QStringLiteral(" · 可计作 1 或 %1 个解放").arg(value),QByteArray(1,char(i)),code);
            item.insert("tribute",value);options.append(located(item,p,l,s));
        }
        publishRequest(QStringLiteral("选择解放（总计 %1–%2）").arg(min).arg(max),options,1,qMin(max,n),cancel,"tribute");
        request_.insert("tributeMin",min);request_.insert("tributeMax",max);
        emit requestChanged();
    } else if(msg==23) {
        if(sumMode>1) throw Error("合计选择模式无效");
        const auto target=r.u32();const int min=r.u8(),max=r.u8();
        QVariantList required;
        for(int group=0;group<2;++group) {
            const int count=r.u8();
            for(int i=0;i<count;++i) {
                const auto code=r.u32();const int p=r.u8(),l=r.u8(),s=r.u8();const auto value=r.u32();
                const auto low=value&0x80000000u?value&0x7fffffffu:value&0xffffu;
                const auto high=value&0x80000000u?0u:value>>16;
                const QString values=high?QStringLiteral("%1 或 %2").arg(low).arg(high):QString::number(low);
                QVariantMap item;
                if(group) item=option(name(code)+QStringLiteral(" · ")+values,QByteArray(1,char(i)),code);
                else item={{"label",name(code)+QStringLiteral(" · ")+values},{"code",code}};
                item=located(item,p,l,s);item.insert("sumValue",value);
                if(group) options.append(item);else required.append(item);
            }
        }
        const int limit=qMin(255-int(required.size()),int(options.size()));
        publishRequest(QStringLiteral("选择卡片，合计%1 %2").arg(sumMode?QStringLiteral("至少"):QStringLiteral("等于")).arg(target),
            options,sumMode?0:min,sumMode?limit:qMin(max,limit),false,"sum");
        request_.insert("sumTarget",target);request_.insert("sumMode",sumMode);request_.insert("requiredCards",required);
        emit requestChanged();
    } else if(msg==25) {
        int n=r.u8();
        for(int i=0;i<n;++i) {auto code=r.u32();int p=r.u8(),l=r.u8(),s=r.u8();options.append(located(option(name(code),QByteArray(1,char(i)),code),p,l,s));}
        publishRequest(QStringLiteral("按所需顺序逐张选择"),options,n,n,true,"sort");
    } else if(msg==26) {
        bool finish=r.u8()!=0,cancel=r.u8()!=0;r.skip(2);
        for(int group=0;group<2;++group) {
            int n=r.u8();
            for(int i=0;i<n;++i) {
                auto code=r.u32();int p=r.u8(),l=r.u8(),s=r.u8(),sub=r.u8();const int index=int(options.size());
                auto item=located(option((group?QStringLiteral("取消已选 · "):QStringLiteral("加入选择 · "))+name(code),QByteArray(1,char(index)),code),p,l,s,sub);
                item.insert("alreadySelected",group==1);options.append(item);
            }
        }
        publishRequest(QStringLiteral("调整选择，完成后点击结束选择"),options,options.isEmpty()?0:1,1,finish||cancel,"cards");
        request_.insert("cancelLabel",finish?QStringLiteral("结束选择"):QStringLiteral("取消选择"));
        request_.insert("finishable",finish);
        emit requestChanged();
    } else if(msg==140||msg==141) {
        int n=r.u8();auto mask=r.u32();
        for(int i=0;i<(msg==140?26:7);++i) if(mask&(quint32(1)<<i))
            options.append(option(desc((msg==140?1020:1010)+i),wire::integer(1<<i)));
        publishRequest(msg==140?QStringLiteral("宣言种族"):QStringLiteral("宣言属性"),options,n,n,false,"mask");
    } else if(msg==132) {
        for(int i=1;i<=3;++i) options.append(option(QStringList{QStringLiteral("剪刀"),QStringLiteral("石头"),QStringLiteral("布")}[i-1],wire::integer(i)));
        publishRequest(QStringLiteral("选择猜拳"),options);
    } else throw Error(QString("尚未支持的对战选择（消息 %1），连接已停止。请先在测试房间使用").arg(msg).toUtf8().constData());
    r.end(); return true;
}
bool DuelSession::sumSelectionValid(int serial,const QVariantList& choices) const {
    if(requestMessage_!=23 || request_.isEmpty() || serial!=serial_
        || choices.size()<request_["min"].toInt() || choices.size()>request_["max"].toInt()) return false;
    auto cards=request_["requiredCards"].toList();const auto options=request_["options"].toList();QSet<int> used;
    for(const auto& choice:choices) {
        bool ok=false;const int i=choice.toInt(&ok);
        if(!ok || i<0 || i>=options.size() || used.contains(i)) return false;
        used.insert(i);cards.append(options[i]);
    }
    if(cards.isEmpty()) return false;
    const qint64 target=request_["sumTarget"].toLongLong();
    qint64 minimum=0,maximum=0,smallest=0x7fffffff;
    QSet<qint64> totals{0};
    for(const auto& card:cards) {
        const auto value=card.toMap()["sumValue"].toUInt();
        const qint64 a=value&0x80000000u?value&0x7fffffffu:value&0xffffu;
        const qint64 b=value&0x80000000u?0u:value>>16;
        const qint64 low=b?qMin(a,b):a;
        minimum+=low;maximum+=qMax(a,b);smallest=qMin(smallest,low);
        if(request_["sumMode"].toInt()==0) {
            QSet<qint64> next;
            // 沿用 core 的正数贡献判定，不允许用 0 值卡凑张数。
            for(auto total:totals) {
                if(a>0 && total+a<=target) next.insert(total+a);
                if(b>0 && total+b<=target) next.insert(total+b);
            }
            totals=next;
        }
    }
    // 超过目标模式同 core：足够且不能多选一张无必要的素材。
    return request_["sumMode"].toInt()==0?totals.contains(target):maximum>=target && minimum-smallest<target;
}
bool DuelSession::tributeSelectionValid(int serial,const QVariantList& choices) const {
    if(requestMessage_!=20 || request_.isEmpty() || serial!=serial_
        || choices.size()<request_["min"].toInt() || choices.size()>request_["max"].toInt()) return false;
    QSet<int> totals{0},used;const auto options=request_["options"].toList();
    const int low=request_["tributeMin"].toInt(),high=request_["tributeMax"].toInt();
    for(const auto& choice:choices) {
        bool ok=false;const int index=choice.toInt(&ok);
        if(!ok || index<0 || index>=options.size() || used.contains(index)) return false;
        used.insert(index);QSet<int> next;const int value=options[index].toMap()["tribute"].toInt();
        for(int total:totals) {if(total+1<=high) next.insert(total+1);if(value>0 && total+value<=high) next.insert(total+value);}
        totals=next;
    }
    for(int total:totals) if(total>=low && total<=high) return true;
    return false;
}
bool DuelSession::materialSelectionComplete(int serial,const QVariantList& choices) const {
    const bool tribute=requestMessage_==20;
    if(!(tribute?tributeSelectionValid(serial,choices):sumSelectionValid(serial,choices))) return false;
    const int remaining=request_["max"].toInt()-int(choices.size());
    if(remaining<=0) return true;
    const auto options=request_["options"].toList();QSet<int> used;
    for(const auto& choice:choices) used.insert(choice.toInt());
    if(!tribute && request_["sumMode"].toInt()!=0) {
        // 已经满足“至少”时，再加卡只会提高最低贡献；检查是否仍有合法追加。
        for(int i=0;i<options.size();++i) if(!used.contains(i)) {
            auto next=choices;next.append(i);if(sumSelectionValid(serial,next)) return false;
        }
        return true;
    }
    const qint64 low=tribute?request_["tributeMin"].toLongLong():request_["sumTarget"].toLongLong();
    const qint64 high=tribute?request_["tributeMax"].toLongLong():low;
    const auto values=[tribute](const QVariant& card) {
        const auto data=card.toMap();const quint32 value=data["sumValue"].toUInt();
        return tribute?QVector<qint64>{1,data["tribute"].toInt()}
            :QVector<qint64>{value&0x80000000u?value&0x7fffffffu:value&0xffffu,value&0x80000000u?0u:value>>16};
    };
    auto cards=tribute?QVariantList{}:request_["requiredCards"].toList();
    for(const auto& choice:choices) cards.append(options[choice.toInt()]);
    QSet<qint64> totals{0};
    for(const auto& card:cards) {
        QSet<qint64> next;
        for(qint64 total:totals) for(qint64 value:values(card)) if(value>0 && total+value<=high) next.insert(total+value);
        totals=next;
    }
    // 保留至少追加一张卡的状态；不能只试加一张，双数值素材可能需再加两张才满足合计。
    QMap<qint64,int> extensions;
    for(int i=0;i<options.size();++i) if(!used.contains(i)) {
        auto next=extensions;
        const auto add=[&](qint64 total,int count) {
            if(total<=high && count<=remaining && (!next.contains(total)||count<next[total])) next[total]=count;
        };
        for(qint64 value:values(options[i])) if(value>0) {
            for(qint64 total:totals) add(total+value,1);
            for(auto it=extensions.cbegin();it!=extensions.cend();++it) add(it.key()+value,it.value()+1);
        }
        extensions=next;
        for(auto it=extensions.cbegin();it!=extensions.cend();++it) if(it.key()>=low) return false;
    }
    return true;
}
bool DuelSession::answer(int serial,const QVariantList& choices) {
    if(!active_||request_.isEmpty()||serial!=serial_) return false;
    const int min=request_.value("min").toInt(),max=request_.value("max").toInt();
    if(choices.size()<min||choices.size()>max) return false;
    QSet<int> used; QByteArray response;
    const auto mode=request_.value("mode").toString();
    if(mode=="sum") {
        if(!sumSelectionValid(serial,choices)) {error_=QStringLiteral("所选卡片的合计数值不符合要求");emit changed();return false;}
        const int required=int(request_["requiredCards"].toList().size());
        wire::u8(response,required+int(choices.size()));response.append(required,'\0');
    }
    if(mode=="cards"||mode=="tribute") wire::u8(response,int(choices.size()));
    for(const auto& choice:choices) {
        bool ok=false;const int index=choice.toInt(&ok);
        if(!ok||index<0||index>=responses_.size()||used.contains(index)) return false;
        used.insert(index);response+=responses_[index];
    }
    if(mode=="tribute") {
        if(!tributeSelectionValid(serial,choices)) {error_=QStringLiteral("选择的解放数量不符合要求");emit changed();return false;}
    } else if(mode=="sort") {
        response=QByteArray(responses_.size(),'\0');
        for(int rank=0;rank<choices.size();++rank) response[choices[rank].toInt()]=char(rank);
    } else if(mode=="mask") {
        quint32 value=0;for(const auto& c:choices) value|=qFromLittleEndian<quint32>(responses_[c.toInt()].constData());
        response=wire::integer(qint32(value));
    }
    if(response.size()>256) {error_=QStringLiteral("响应超过当前协议长度限制");emit changed();return false;}
    error_.clear();
    send(quint8(responseOpcode_),response);clearRequest();return true;
}
void DuelSession::cancelRequest(int serial) {
    if(!active_||request_.isEmpty()||serial!=serial_||!request_.value("cancelable").toBool()) return;
    QByteArray response=request_.value("mode")=="places"?QByteArray(3,'\0'):wire::integer(-1);
    send(quint8(responseOpcode_),response);clearRequest();
}
}
