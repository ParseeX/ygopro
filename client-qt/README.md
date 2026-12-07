# Qt Quick 客户端

Windows 优先的独立客户端入口，保留原版 `gframe` 与构建流程。当前为**基础联机测试版**：可接入旧版单局房间、提交卡组、准备和发送基础决斗响应，尚不能替换正式匹配客户端。

## 当前范围

- 现代竞技风的对战布局：左上对方墓地、左下对方除外；右上我方除外、右下我方墓地；底部小卡图与效果文本。
- 场地沿用原版相机的俯视关系，将视点距离调整为基准的 1.8 倍，减轻两侧内收；远端与近端宽度比约 77%。手牌、区域列表与详情保持正向。卡片在投影前统一为 177:254，窗口缩放只做等比适配。
- 只读加载 `cards.cdb`、`expansions/*.cdb` 和字符串，按卡号或卡名查询。扩展卡库按文件名排序覆盖基础卡库。
- 优先使用本地 `pics`、`expansions/pics` 中的 JPG/PNG；缺失时显示卡名和类型，不下载图片。
- 读取同一资源目录的 `textures/cover.jpg` 与 `textures/bg.jpg`，显示真实卡背及原有自定义背景。未知卡片只显示卡背，不读取隐藏卡面的卡号。
- 未连接时提供固定示例场面；连接后改用服务器状态，显示玩家、LP、回合阶段、连锁数量、手牌、场地魔法和卡组数量。场上守备怪兽横置；未公开身份不传给 QML。
- 独立于 UI 的多卡选择校验，支持同名卡不同实例、数量限制、取消和稳定的结果顺序。
- TCP 拆包、入房握手、版本错误、断线、等待室、身份切换、只读 `.ydk` 提交、准备、房主开始。
- 支持猜拳、先后攻、召唤/攻击/阶段操作、是/否、选项、选卡、连锁、区域、表示、解放、排序、逐次选取/取消、种族/属性/数值宣言。响应保留服务器索引，校验重复与过期请求，不自动替玩家作答。

2026-12-08 已按原版操作录像调整基础交互：悬停卡片显示详情，左键在卡片旁展开该实例的召唤/盖放/发动菜单；阶段操作独立放在场地下方。选择放置位置时直接点击高亮格子，对方场地区域按其视角镜像。额外卡组和不可直接点选的候选卡使用卡图列表；场上素材与对象直接点击高亮卡片。右键/Esc 收起操作菜单，或在规则允许时取消/结束选择；效果“是/否”确认只需点击一次。

同日修正自由时点：先询问是否连锁，点“是”只返回场地，再点击具体卡片的发动菜单；点“否”才发送不连锁响应。必须发动时直接进入选卡，不提供放弃选项。右键先收起卡片菜单，再返回询问。效果询问按原版替换区域、卡名占位符；仅怪兽区使用守备旋转，我方逆时针 90°，魔陷保持竖直；手牌的位置数据不再生成“盖放”标记。

同时修正连接销毁时的断线回调：在成员释放前停止网络回调，避免退出时访问已销毁的请求状态；测试覆盖销毁已连接会话时不再发布状态信号。

交互基准是用户原有客户端。除已明确要求的美化、底部详情、两侧墓地/除外分区等改进外，保留原版操作习惯，不自行设计替代流程。2026-12-08 实际运行原版自带残局，对照了卡片旁菜单、场地选位、守备朝向和连锁询问。仍需补齐的差异包括原版的时点控制、询问中的事件上下文、场上数值/状态提示和部分特殊选择；阶段按钮的位置、菜单文案与高亮表现也尚未完全对齐。

联机规则由原服务器结算。换备、双打、指示物分配、合计数值、卡名宣言、部分特殊场面消息仍未实现，遇到未支持消息会停止连接并明确报错。尚未完成整局胜负、MyCard 正式启动链路和线上中途观战验收。录像、卡组编辑、手牌推断及效果次数记录也未迁移；原版仍是正式对战入口。

## 构建与运行

需要 Windows x64、Visual Studio 2022 C++ 工具链、CMake 3.24+、Qt 6.8+ 的 MSVC 2022 x64 SDK。当前验证基线为 Qt 6.8.3。使用 Qt Core/Gui/Qml/Quick/QuickControls2/Sql/Network；测试另外使用 Qt Test。动态链接，不引入 WebView 或 Python 运行时。

已有 Qt SDK 时：

```powershell
./client-qt/build.ps1 -QtPath C:/Qt/6.8.3/msvc2022_64 -Deploy
./build/qt-client-portable/YGOProQuick.exe --data-root D:/github/ygopro
```

也可以把开发 SDK 安装在忽略的 `build` 目录。`aqtinstall` 仅是开发机的下载工具，不是客户端运行依赖：

```powershell
python -m venv build/qt-tools
./build/qt-tools/Scripts/python.exe -m pip install aqtinstall==3.3.0
./build/qt-tools/Scripts/python.exe -m aqt install-qt windows desktop 6.8.3 win64_msvc2022_64 --outputdir build/qt-sdk --archives qtbase qtdeclarative qtshadertools qtsvg
./client-qt/build.ps1 -Deploy
```

显式传入 `--data-root` 或在界面中选择资源目录时，以该目录为准。默认启动先从自身目录向上寻找同时有 `cards.cdb` 和 `pics` 的完整资源；没有完整资源时检查 `%APPDATA%/MyCardLibrary/ygopro`；再回退到只含卡库的上级目录或工作目录。开发阶段不会保存设置或修改旧版配置、卡库和卡组。

若已有开发版正在运行，可用 `./client-qt/build.ps1 -Deploy -DeployPath ./build/qt-client-preview` 生成另一份程序，不覆盖正在使用的 EXE。

运行部署目录里的 EXE，保留旁边的 Qt DLL 和插件目录；不要单独运行 `build/qt-client/Release` 中尚未部署运行库的 EXE。打包脚本会清除验证子进程的 SDK 搜索路径并实际启动程序，检查 Qt、SQLite 插件和 QML 能否独立加载。

```powershell
./build/qt-client-portable/YGOProQuick.exe --data-root D:/github/ygopro --software --smoke-test --capture D:/github/ygopro/build/qt-client-preview.png
```

`--smoke-test` 验证 QML 加载、模型选卡和隐藏卡详情后退出。构建脚本还会运行 Qt Quick Test，覆盖真实鼠标选卡/确认、键盘激活、搜索、隐藏卡详情、图片加载、透视卡面点击，以及 1100×760、1440×940、2560×1360、1920×800 四种布局的卡片比例；这些检查仍不等于联网验收。

`--software` 是可选的软件渲染兼容模式，不改变正常启动的默认图形后端。本机 GPU 的 `grabWindow()` 在 150% 缩放下输出有留白，软件渲染抓图正常。已另外检查默认 GPU 的实际窗口与最大化显示，没有出现该留白；不同显卡、其他 DPI 和干净 Windows 系统仍未验收。

## 模块分工与后续接入

- `CardCatalog`：卡库读取和展示资料，不依赖 Irrlicht，不写入原数据。
- `SelectionSession`：纯 C++ 的有界多卡选择；当前只覆盖这一类选择，不代替祭品、合计数值、排序等其他协议要求。
- `DuelSession`：TCP、等待室和待响应请求，不依赖 QML 或 Irrlicht。
- `DuelState`：按消息原子更新卡片实例、区域、LP 与回合；异常半包不污染原状态，隐藏更新清除身份，兼容旧版定长空白查询与保留查询位。
- `ClientController`：向 QML 提供真实场面和本地卡库资料；未连接前才使用 `createPreview()`。
- `qml`：窗口、区域、卡片和底部详情。不承担协议解析或规则判断。
- `DuelInteraction.qml`：将服务器选项映射为卡片旁菜单、位置高亮、卡图列表和局部选择。保留原始响应索引与请求序号，用实例编号区分同名卡；未适配的请求继续使用 `ResponseDialog`。
- `DuelField.qml`：将保持比例的卡面和全部场地区域放在同一个平面，再通过 [Qt Quick Matrix4x4](https://doc.qt.io/qt-6/qml-qtquick-matrix4x4.html) 透视投影；点击坐标由 Qt 随同一变换映射。

### 连接方式与 MyCard 衔接

界面顶部“联机”可填写地址、端口、昵称和入房参数；连接后可选择卡组、准备或转为观战。CLI 保留原版参数含义：`-h` 地址、`-p` 端口、`-n` 昵称、`-w` 入房参数、`-d` 卡组、`--deck-category` 卡组子目录、`-j` 加入、`-k` 保留窗口。帮助使用 `--help`，资源目录使用 `--data-root`。不会保存入房参数或打印认证负载。

```powershell
# 仅用于自己开的隔离测试房间
./build/qt-client-network/YGOProQuick.exe -h 127.0.0.1 -p 17912 -n QtTest -j --spectate
# 入房握手检查，成功后自动退出
./build/qt-client-network/YGOProQuick.exe -h 127.0.0.1 -p 17912 -n QtTest -j --spectate --connection-check
```

协议默认 `0x1362`，也可显式传入 `--protocol-version`。传输仍采用原版 2 字节小端长度与 1 字节消息类型；握手依次为 `EXTERNAL_ADDRESS`、`PLAYER_INFO`、`JOIN_GAME`，保留 UTF-16 定长字段和填充。协议依据本仓库 `gframe/network.h`、`duelclient.cpp`、`single_duel.cpp`、`ocgcore/card.cpp`；查询字段还对照了[上游定义](https://github.com/Fluorohydride/ygopro-core/blob/master/common.h)及[上游解析](https://github.com/Fluorohydride/ygopro/blob/master/gframe/client_card.cpp)。

MyCard 仍负责登录与匹配。已核对本机安装包中的 `ygopro.component.ts` 与 `app.ts`：它通过启动模板将服务器、入房参数和用户名交给子进程。本次兼容这些命令行参数，**没有修改 MyCard 启动目标，也没有替换安装目录里的原版 EXE**。线上入口已返回真实协议回复，但拒绝临时测试昵称并提示用户信息读取失败；这不等于认证入房成功。完整衔接仍需在用户方便时，用 MyCard 正常提供的启动参数完成验证。

### 验证范围

- 模型、网络自动测试覆盖 UTF-16、定长握手、TCP 分片、断线、越界/截断回滚、隐藏卡更新、查询保留位、响应索引、重复与过期响应、双方放置位置、解放数量、排序和逐次选择。
- 2026-12-07 已用安装版旧客户端在独立 `build/legacy-network-fixture` 目录开房，实际通过入房与观战身份检查；两个新协议客户端完成准备、猜拳、先后攻、召唤、攻击、进墓和至少四个回合。
- 该次真实对局测试整体没有通过：后加入的观战连接超时，旧版内置服务器在开局后停止接受连接。测试已调整为开局前加入观战，重跑及新界面实际联调因用户需要使用桌面而延期，不能把调整后的测试写成已通过。
- 模型、网络及 QML 自动测试通过，覆盖同名卡菜单、右键关闭、透视场地区域点击、额外卡组卡图选择、素材选择、单击效果确认和协议实例映射。新增连锁两步操作、强制发动、右键返回询问、请求替换、原始响应索引、手牌标记、效果占位符及守备方向回归测试。
- 2026-12-08 使用更新后的完整运行包，在可见窗口和本机固定协议消息夹具中验证了“是 → 场地 → 点卡 → 发动”、效果询问文字和“否”响应；点“是”不会提前发送选择。卡图、魔陷竖直、我方逆时针守备及手牌无“盖放”标记已检查。此项是固定消息场景验收，不代表与真实规则引擎完成整局；上述真实旧版房间测试仍未重跑。

可选的真实旧版房间测试不会默认运行。手动启动隔离房间、将旧房主转为观战后，设置 `YGO_TEST_PORT` 与 `YGO_TEST_DECK`，运行 `quick_client_network_tests legacyRoomIntegration`，再点击旧房主的开始按钮。它只连接回环地址。未指定端口时该项明确跳过；不访问线上账号、不自动参加正式匹配。

下一步是补齐特殊选择与场面消息、完成开局前观战/整局测试，再接 MyCard 实际启动链路。合计、指示物、卡名宣言、换备、旧规则独立灵摆区等尚未完成，不能将这些缺口视为仅界面装饰。

Qt SDK 版本升级、发布包许可材料和依赖清单需在正式发布前整理；本目录不改变仓库原有许可证。开发 SDK 与生成的 EXE 不提交到 Git。

## 回退

本入口与旧版独立。继续启动原有 YGOPro 即可回到旧版；需要撤销源码时可回退本目录对应提交，不需要修改服务器或恢复卡库。
