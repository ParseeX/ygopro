# Qt Quick 客户端

Windows 优先的独立客户端入口，保留原版 `gframe` 与构建流程。当前完成的是**第一阶段交互基础**，不是可联网对战的替代客户端。

## 当前范围

- 现代竞技风的对战布局：左上对方墓地、左下对方除外；右上我方除外、右下我方墓地；底部小卡图与效果文本。
- 场地沿用原版相机的俯视关系，将视点距离调整为基准的 1.8 倍，减轻两侧内收；远端与近端宽度比约 77%。手牌、区域列表与详情保持正向。卡片在投影前统一为 177:254，窗口缩放只做等比适配。
- 只读加载 `cards.cdb`、`expansions/*.cdb` 和字符串，按卡号或卡名查询。扩展卡库按文件名排序覆盖基础卡库。
- 优先使用本地 `pics`、`expansions/pics` 中的 JPG/PNG；缺失时显示卡名和类型，不下载图片。
- 读取同一资源目录的 `textures/cover.jpg` 与 `textures/bg.jpg`，显示真实卡背及原有自定义背景。未知卡片只显示卡背，不读取隐藏卡面的卡号。
- 固定示例场面，点击卡片查看真实卡库资料；自己的已知盖卡淡化显示，未公开卡片不把身份传给 QML。
- 独立于 UI 的多卡选择校验，支持同名卡不同实例、数量限制、取消和稳定的结果顺序。

尚未实现 MyCard/房间连接、真实决斗消息适配、规则结算、录像播放、换备、卡组编辑、手牌推断和效果次数记录。示例选卡不会发送网络操作。原版仍是实际对战入口。

## 构建与运行

需要 Windows x64、Visual Studio 2022 C++ 工具链、CMake 3.24+、Qt 6.8+ 的 MSVC 2022 x64 SDK。当前验证基线为 Qt 6.8.3。使用 Qt Core/Gui/Qml/Quick/QuickControls2/Sql；测试另外使用 Qt Test。动态链接，不引入 WebView 或 Python 运行时。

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
- `ClientController`：向 QML 提供展示数据。当前 `createPreview()` 提供明确标记的示例场面，后续由真实决斗状态替换。
- `qml`：窗口、区域、卡片和底部详情。不承担协议解析或规则判断。
- `DuelField.qml`：将保持比例的卡面和全部场地区域放在同一个平面，再通过 [Qt Quick Matrix4x4](https://doc.qt.io/qt-6/qml-qtquick-matrix4x4.html) 透视投影；点击坐标由 Qt 随同一变换映射。

下一阶段应首先建立真实决斗状态及协议适配，再用记录的消息序列验证卡片移动、选卡和连锁。不能将现在的固定预览实例编号直接当作服务器协议索引。

### 现有服务器接入调查

当前只完成源码与本机 MyCard 启动流程调查，尚未建立真实服务器连接，也没有修改 MyCard 的启动目标。

- 启动入口见 [`gframe.cpp`](../gframe/gframe.cpp)：`-n` 昵称、`-h` 地址、`-p` 端口、`-w` 入房参数、`-d` 卡组、`-j` 加入。当前 Qt 入口的 `-h` 帮助和 `-d` 资源目录短参数与之冲突；接入时须保留旧参数含义，帮助和资源目录使用 `--help` / `--data-root`。本机 MyCard 的 `ygopro.component.ts` 将服务器、入房参数和用户名交给应用启动模板，再由 `app.ts` 启动子进程；建议先沿用其登录、匹配流程，启动目标如何配置还需验证。
- 传输与握手见 [`duelclient.cpp`](../gframe/duelclient.cpp) 的 `ClientRead` / `ClientEvent`：TCP 包头为 2 字节小端长度（包含消息类型，不含长度字段），随后是 1 字节类型和负载。入房依次发送 `EXTERNAL_ADDRESS`、`PLAYER_INFO`、`JOIN_GAME`。字段布局见 [`network.h`](../gframe/network.h)，必须保留 UTF-16、定长字段和填充字节；不能按新 C++ 结构体的默认布局随意重排。当前源码版本为 `0x1362`，目标服务器是否接受需实际握手验证。
- 决斗接入点是 `STOC_GAME_MSG → ClientAnalyze`。原实现直接操作 `mainGame`、Irrlicht 控件并等待动画帧，不能整段直接链接到 Qt 界面。应分离消息解码、决斗状态、待响应请求，再更新 QML。动作结果经 `CTOS_RESPONSE` 发回，由服务器负责联机规则结算。

建议按以下顺序接入，无需先重写服务端：

1. 兼容启动参数，完成 TCP 拆包、握手、版本错误与断线处理；用本地协议测试及测试房间验证。
2. 连接等待室或观战，显示真实玩家、LP、手牌数量、卡片移动、回合、阶段与连锁；只显示服务器已公开的身份。先替换示例场面，验证收到的消息能正确还原场地。
3. 接入卡组提交、准备、猜拳/先后攻，以及是/否、选项、选卡、位置、连锁等响应。不同选择类型分别实现，不能用当前示例的“选两张”替代，遇到未支持的请求也不能自动作答。
4. 再验证完整对局、换备和异常断线，与旧客户端对照同一测试场面的消息及结果。完成之前不把正式匹配当作兼容性测试。

后续实现需新增独立的连接与协议模块；网络实现可以评估 Qt Network 或沿用 libevent。本次未新增网络依赖，也未改写现有联机代码。

Qt SDK 版本升级、发布包许可材料和依赖清单需在正式发布前整理；本目录不改变仓库原有许可证。开发 SDK 与生成的 EXE 不提交到 Git。

## 回退

本入口与旧版独立。继续启动原有 YGOPro 即可回到旧版；需要撤销源码时可回退本目录对应提交，不需要修改服务器或恢复卡库。
