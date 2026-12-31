<h1 align="center">桌面背后的世界 · DesktopWorld</h1>

<p align="center">
  一座住在 Mac 桌角的像素小城。你在访达按下 <kbd>⌘</kbd> + <kbd>C</kbd>，阿速就在复印社抱起一只纸箱。
</p>

<p align="center">
  <a href="https://github.com/ibaixiongi/DesktopWorld/releases/download/v2.0.0/DesktopWorld-macOS-universal.zip"><strong>下载 macOS 版 v2.0.0</strong></a> ·
  <a href="#下载安装">安装说明</a> ·
  <a href="https://github.com/ibaixiongi/DesktopWorld/releases/download/v2.0.0/DesktopWorld-Tour.mp4"><strong>下载演示视频（54 秒）</strong></a> ·
  <a href="#效果截图">效果截图</a> ·
  <a href="#从源码构建">源码构建</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Previews/City.png">
    <img src="Previews/TourPreview.png" width="768" alt="8 秒循环预览，白天货车抵达仓库，黄昏居民撑伞走过工地，夜晚广场亮起舞池灯光">
  </picture>
</p>

小岛上住着十二位居民。你下载文件，泡芙在蓝色仓库门口等货车。你打开应用，小满就带着吊车来盖楼。CPU 一忙，路口堵成一团，连总机都开始冒汗。等你离开键盘，小渔会去湖边钓鱼，偶尔钓起一只进水的鼠标。

DesktopWorld 是用 Swift 和 SpriteKit 开发的 macOS 菜单栏应用。上方是 8 秒循环预览，可以[查看完整巡游的时间表](#演示视频)。预览图和视频加了天空背景，实际运行时[岛外透明](Previews/Island.png)，默认开启鼠标穿透。

## 下载安装

**macOS 13 或更高版本**，Apple 芯片和 Intel Mac 共用一个安装包。

1. 下载 [**DesktopWorld-macOS-universal.zip**](https://github.com/ibaixiongi/DesktopWorld/releases/download/v2.0.0/DesktopWorld-macOS-universal.zip)（约 1.6 MB）。也可以在 [v2.0.0 发布页](https://github.com/ibaixiongi/DesktopWorld/releases/tag/v2.0.0) 的 **Assets** 下找到它。标为 `Source code` 的压缩包供开发者使用。
2. 在访达中双击 ZIP 解压，把「桌面背后的世界.app」拖入「**应用程序**」文件夹。
3. 从「应用程序」打开「桌面背后的世界」。首次巡游约 54 秒，随后小岛会缩到右下角，切回「实况」。

**找不到控制台？** 点屏幕顶部菜单栏里的微笑小电脑。应用不会常驻程序坞。

> **如果 macOS 提示无法验证开发者**，这是因为发布版使用本地临时签名，尚未经过 Apple 公证。仅在确认来源可信且文件完整后，按 [Apple 官方说明](https://support.apple.com/zh-cn/102445)操作。先尝试打开一次，再到「系统设置 → 隐私与安全性」找到本应用，点「仍要打开」并确认。若提示文件已损坏或会损害电脑，请停止安装。也可以[从源码构建](#从源码构建)。

<details>
<summary>可选 · 校验安装包的 SHA-256</summary>

把 [SHA256SUMS.txt](https://github.com/ibaixiongi/DesktopWorld/releases/download/v2.0.0/SHA256SUMS.txt) 和 ZIP 放在同一文件夹。假设两者都在「下载」中，打开「终端」执行以下命令，只校验安装包，无需下载视频。

~~~sh
cd ~/Downloads
grep '  DesktopWorld-macOS-universal\.zip$' SHA256SUMS.txt | shasum -a 256 -c -
~~~

看到 `DesktopWorld-macOS-universal.zip: OK` 表示校验通过。若同时下载了完整视频，可运行 `shasum -a 256 -c SHA256SUMS.txt` 检查两个文件。

</details>

## 演示视频

[**下载 54 秒完整巡游**](https://github.com/ibaixiongi/DesktopWorld/releases/download/v2.0.0/DesktopWorld-Tour.mp4) · MP4 · 1536 × 864 · 约 30 MB · 无声

| 时间 | 留意这些细节 |
| --- | --- |
| 00:00 | 复印社开始打包，送货车和回收车接着出发。 |
| 00:09 | 吊车开始搭楼。雨落下来，街上的居民撑起伞。 |
| 00:15 | 仓库门口堆满箱子，车队堵在路口。几秒后信号塔亮起红灯。 |
| 00:29 | 小城入冬，雪花落在屋顶和树梢。 |
| 00:37 | 广场架起唱盘，居民跳起舞来。到第 45 秒，留意天上的邮政飞艇。 |

在 Mac 上，点 **菜单栏小电脑 → 城市 → 演示** 即可循环播放。想看自己的操作如何影响城市，点「实况」。也可以在调度台单独点「堵车」或「摸鱼」，这些按钮只模拟事件，不会改动文件或刻意增加 CPU 负载。

## 效果截图

### 从白天到深夜

<p align="center">
  <img src="Previews/City.png" width="49%" alt="春日白天，居民在樱花树下约会，货车在仓库卸货">
  <img src="Previews/Dusk.png" width="49%" alt="黄昏的晚高峰，车辆在喷泉路口排队，仓库外堆满纸箱">
  <img src="Previews/Snow.png" width="49%" alt="冬日雪景，树木和屋顶覆雪，居民在公园堆雪人">
  <img src="Previews/Night.png" width="49%" alt="夜间广场舞会，摩天轮、灯塔和街灯一起亮起">
</p>

在「世界 → 四季与天气」里试试[雨天](Previews/Rain.png)、[雷雨](Previews/Storm.png)或雪天。在「设置 → 昼夜」切换光照，随时可以回到「自动」。

### 从调度台到居民家

<p align="center">
  <img src="Previews/Console.png" width="32%" alt="城市调度台，可切换实况与演示、模拟六种事件或退出">
  <img src="Previews/Residents.png" width="32%" alt="居民名册，查看快递员阿速的心情、体力和想法">
  <img src="Previews/Home.png" width="32%" alt="栗子的深夜吧台，地毯上的猫和记录着咖啡礼物的日记">
</p>

点「居民」选一张头像，送杯咖啡，再去右侧的「小屋」看看日记。还可以查看[世界面板](Previews/World.png)、[成长地标](Previews/Growth.png)、[系统联动](Previews/Signals.png)和[显示设置](Previews/Settings.png)。

## 常用操作

- **显示或隐藏**　按 <kbd>Control</kbd> + <kbd>Option</kbd> + <kbd>W</kbd>，或右键点菜单栏小电脑。
- **点选居民或拖动小岛**　在「设置」里关闭「鼠标穿透」。想保留穿透，也可以把指针停在岛上，用悬停工具栏移动或缩放。
- **开启文件夹联动**　在「设置 → 实况事件与文件夹」选择工作文件夹或下载文件夹。只有城市可见且处于实况模式时才接收系统事件。
- **完全退出**　把指针停在小岛上，点工具栏最右侧的红色「退出」。也可以打开菜单栏面板，点右上角「退出」或按 <kbd>⌘</kbd> + <kbd>Q</kbd>。

<p align="center">
  <img src="Previews/Toolbar.png" width="478" alt="小岛悬停工具栏，最右侧的红色按钮可完全退出应用">
</p>

<details>
<summary>展开查看工具栏、居民互动与世界设置</summary>

工具栏从左到右依次是拖动、缩小、放大、桌角与自由布局切换、鼠标穿透、控制台、隐藏和退出。开启鼠标穿透后，点击城市主体会落到下方窗口，工具栏仍然可用。可在[设置](Previews/Settings.png)关闭工具栏，或固定到左下角、右下角。切回「自由」会恢复收起前的布局。直接拖动或缩放会以当前位置开始新的自由布局。

| 操作 | 效果 |
| --- | --- |
| 左键点菜单栏小电脑 | 打开城市、居民、世界与设置，隐藏城市后仍然可用 |
| 在居民名册中选择头像 | 查看性格、心情、体力、好友和当前想法，黄色箭头标出该居民 |
| 打个招呼、送杯咖啡 | 小人用不同的台词和动作回应。咖啡补充体力，每位居民每 30 秒可以收一杯 |
| 居民 → 居民名册右侧的「小屋」 | 看房间、生活日记与礼物，换软装配色，邀请空闲的居民回家 |
| 世界 → 城市成长 | 查看开放条件，点按预览任意阶段，18 秒后自动结束 |
| 世界 → 四季与天气 | 独立选择季节与晴、雨、雷雨、雪，切回「自动」恢复本地模拟 |
| 世界 → 系统联动 | 模拟充电、断网、内存紧张或音乐，16 秒后结束，重复点按可提前停止 |
| 关闭「悬浮在窗口上方」 | 城市留在桌面层，正常应用窗口可以盖在上面 |
| 打开「低功耗」 | 减少烟雾、花瓣和萤火虫等粒子，保留所有居民和任务 |

</details>

## 居民的家和成长进度

<details>
<summary>查看居民日记、六个成长阶段和隐藏的小细节</summary>

岛的左上角是云上街，三栋住宅共有十二扇窗。关闭鼠标穿透后，可以直接点窗拜访。每人都有固定住址和工作台，窗外会跟着城市变天。有人回家时会从窗边探头，主人不在时，屋里还有一只猫。给居民送咖啡，第二天打招呼时，他们有机会提起这杯礼物。生活日记只留最近八条，同一天的同类经历会合并。

在实况下显示城市并使用电脑时，成长时钟才会前进。空闲满 60 秒、隐藏城市、电脑休眠和演示期间都不累计时长。预览地标不会跳过开放条件。操作居民、修改配色等互动在演示期间也会保存。

| 累计使用 | 新地标 | 变化 |
| --- | --- | --- |
| 开始 | 云端小镇 | 十二位居民与独立住宅 |
| 5 分钟 | 微风电站 | 风车转动，充电时加速 |
| 30 分钟 | 环岛缆车 | 缆车在住宅与总机之间穿梭 |
| 1 小时 30 分钟 | 星灯港口 | 码头通航，灯塔和渡船出现 |
| 4 小时 | 月亮乐园 | 摩天轮开放，入夜后亮起彩灯 |
| 8 小时 | 飞空邮局 | 运送信件的飞艇飞过城镇 |

天气根据本地日期和时间模拟，不调用定位或联网查询天气。自动季节按北半球月份划分，每 15 分钟重新计算天气。演示使用加速的四季与天气，手动选择始终优先。雨中有人撑伞赶路，雷雨有局部闪电，雪天屋顶和树木覆雪，居民会到公园堆雪人。

**值得留意的小事**

- 小渔的浮漂动了，收竿时可能钓起锦鲤、旧雨靴、软盘或一只进水的鼠标。
- 桃子和青禾会在樱花树下碰面。打开名册，轮流看一看两个人的想法。
- 看看堵车时总机的表情。夜里再去湖边找萤火虫，路灯和招牌也会渐渐亮起。

</details>

## 实况是怎样工作的

应用在本机运行，不会修改所观察的文件。启动时不扫描磁盘，不需要辅助功能、录屏或完全磁盘访问权限。

<details>
<summary>查看十种实况事件、权限范围、存档和资源占用</summary>

| 来源 | 居民的反应 | 范围与限制 |
| --- | --- | --- |
| Finder 文件复制 | 把复印社的纸箱送去总机 | Finder 在前台且剪贴板变化时只查询是否含文件 URL 类型。不会读取剪贴板内容或 URL。可以单独关闭。复制信号并不保证最终发生了粘贴 |
| 自选工作文件夹 | 新文件触发搬箱，移出或删除触发回收 | 系统无法可靠区分新建、复制与移入，移出也不一定是删除 |
| 自选下载文件夹 | 运输车进城，工人在蓝色仓库卸货 | 过滤常见下载临时后缀，以最终文件出现推断下载完成，普通新增也可能触发 |
| 应用启动和激活 | 吊车施工、逐层盖楼、挂出应用图标 | 同一进程 90 秒内只触发一次。市内动态显示实际应用名。无法取得图标时使用类别招牌或星星 |
| CPU 忙碌 | 车辆排队、鸣笛，总机开始冒汗 | 每 1.5 秒取一次全机负载，连续两次达到 78% 进入拥堵，连续两次降至 59% 以下解除 |
| 输入空闲 | 居民去公园休息、聊天、约会或摸鱼 | 只查询距上次输入的秒数，达到 60 秒进入空闲，不记录按键内容 |
| 充电 | 总机亮起电池灯，电路板上跑过电流 | IOKit 区分使用电池、已接电和充电中。无内置电池的 Mac 可用模拟。电池供电且电量不超过 15% 时会降帧 |
| 断网 | 信号塔亮起红色警报，维修员出动 | NWPathMonitor 检测网络路径，无法保证具体网站可用 |
| 内存压力 | 云朵仓库的箱子堆到门口 | 监听系统的警告、严重和恢复事件。模拟不分配额外内存来制造压力 |
| 音乐 | 广场架起唱盘，居民结伴跳舞 | 根据 Apple Music、Spotify 播放通知判断，macOS 14.2 及以上还检查部分播放器的音频输出状态，包括网易云音乐和 QQ 音乐。浏览器和未支持的播放器不会触发，部分版本可能漏报。可在「设置 → 实况事件与文件夹」关闭 |

**启用文件夹联动**时，从菜单栏进入「设置 → 实况事件与文件夹」，按用途选工作目录或下载目录。建议只选择常用的小范围目录。macOS 可能提示确认访问所选位置。减号只会停止观察。系统文件事件会合并，极短的变化、网络卷、部分系统临时目录以及休眠期间的操作可能无法识别。

只有实况模式在城市可见时接收系统信号。演示、隐藏和休眠时暂停订阅。隐藏或休眠还会暂停模拟、工具栏轮询与渲染。悬停判断只短时比较当前指针位置和岛屿像素，不记录鼠标轨迹。音乐检测不录音，不保存曲目。所选目录路径和显示偏好保存在本机用户偏好中。应用名称、缩小后的图标和最近 60 条动态只存在本次进程内。所有图形与模拟均在本机生成，无第三方依赖或联网服务。

存档位于 `~/Library/Application Support/local.desktopworld.pixelcity/city.json`。保存成长时长、居民体力与情绪、关系、完成的任务数量、钓鱼次数、咖啡冷却、软装和日记。每分钟左右自动保存，互动、隐藏、休眠、退出也会写入。原子写入保留上一份有效的 `city.previous.json`。两个文件均损坏或版本不兼容时会保护原档并在设置中提示。

日常散步时目标帧率为 15 fps，有任务、选中居民或巡游演示时为 30 fps。系统进入低电量模式、电池供电不足、内存压力严重、检测到实际 CPU 拥堵或开启低功耗时，目标会降到 12 fps。SpriteKit 会根据显示器刷新率调整实际帧率。

</details>

## 从源码构建

在 macOS 13 或更高版本上，使用 Swift 5.9 或以上版本，建议安装带 macOS 14.2 或更新 SDK 的 Xcode。构建脚本会生成适用于本机架构的应用，并使用本地临时签名。

~~~sh
git clone https://github.com/ibaixiongi/DesktopWorld.git
cd DesktopWorld
./Scripts/build.sh
open "dist/桌面背后的世界.app"
~~~

已在项目根目录时，运行 `./run.sh` 即可构建并启动。双击 `Package.swift` 可以在 Xcode 中打开项目。

<details>
<summary>打包通用版、导出截图和视频</summary>

用 `./Scripts/package.sh` 构建通用版本。打包脚本使用 Python 3 标准库，仅打包应用的四个必要文件，检查本地路径、解压后的签名与可执行文件。仅需要本机调试构建时运行 `./Scripts/build.sh debug`。

可以独立导出透明 PNG、带天空的日落场景或 MP4 巡游。下面的命令在工程根目录执行。

~~~sh
swift run -c release WorldPreview .build/transparent.png 4.55 clear
swift run -c release WorldPreview .build/dusk.png 20.5 sky dusk
swift run -c release WorldPreview .build/winter.png 34.5 sky full snow
swift run -c release WorldPreview .build/room.png 7 room night
swift run -c release WorldPreview .build/tour.mp4 movie
xcrun swift Scripts/StripMetadata.swift .build/transparent.png .build/dusk.png .build/winter.png .build/room.png .build/tour.mp4
~~~

公开预览素材前，可用 `Scripts/StripMetadata.swift` 清除截图的 EXIF 和显示器配置，以及本项目导出的 MP4 的创建与修改时间。该脚本针对本项目生成的文件格式。

</details>

## 测试与排查

v2.0.0 在 Apple 芯片 Mac 上完成了调试与发布配置测试，各 34 项通过。Intel 版本已完成编译和签名检查，尚未在 Intel Mac 上实测。

<details>
<summary>查看测试结果、资源占用和复现命令</summary>

| 检查 | 实测结果 |
| --- | --- |
| Swift 调试与发布配置 | 各 34 项通过，覆盖寻路、并发任务、跨日记忆、备份恢复、天气、四种联动、CPU 判断、文件事件与画面遮挡 |
| 独立应用与 ZIP 解压版 | 三轮各 89 项检查通过。分别从控制台、悬停工具栏及居民页 ⌘Q 退出，确认收到终止通知。解压版二进制一致，两种架构的本地签名均有效 |
| 首次巡游 | 12 项检查通过。隐藏时暂停，复显后累计播放 54.01 秒，自动回到实况并缩到右下角，未计入成长 |
| 加速模拟 | 8 小时有效使用，另加 8 次空闲休息。1,440 项工作全部完成，经过 6 个成长阶段，逐小时验证存档读回 |
| 视频 | 1536 × 864，24 fps，54 秒，逐帧解码确认 1,296 帧时间戳连续 |
| 资源占用 | 右下角 288 × 192 点实测。隐藏时停止绘制，CPU 占单个核心的 0.06% |

资源测试使用同一个发布版进程，取各阶段内的渲染帧数和进程 CPU 时间。

| 场景 | 采样时长 | 实测帧率 | 单核 CPU 占比 |
| --- | --- | --- | --- |
| 桌角实况 | 10 秒 | 18.04 fps | 3.38% |
| 堵车与送货 | 8 秒 | 35.93 fps | 4.70% |
| 低功耗 | 7 秒 | 15.34 fps | 2.59% |
| 隐藏 | 5 秒 | 0 fps | 0.06% |

各阶段的系统负载和城市活动不同，数值会随屏幕、硬件和当前任务变化。

~~~sh
swift test
swift test --configuration release
./Scripts/check.sh
~~~

可单独复现 8 小时加速模拟。它直接驱动模拟时钟，跳过桌面渲染和真实传感器。

~~~sh
mkdir -p .build
xcrun swiftc -O -whole-module-optimization -parse-as-library Sources/WorldCore/*.swift Scripts/DayCheck.swift -o .build/DayCheck
.build/DayCheck
~~~

集成测试在 `.build` 内创建唯一的临时目录，执行真实的复制、改名、临时下载文件转正和删除，再清理测试文件。如果环境禁止 CoreServices 文件事件，需要在常规 macOS 会话下运行。检查脚本还会启动图形应用，向它自己的窗口发送点击，检查菜单、互动、透明、快捷键注册和暂停状态，导出应用自己的面板与 SpriteKit 纹理，并检查测试目录的变化是否实际触发居民和货车出发。

应用事件测试用正在运行的 Finder 在进程内模拟系统通知，快捷键测试向自身的 Carbon 回调发送事件。两者均不控制其他应用。实际读取本机 CPU、电源和网络路径。高负载、充电、断网、内存压力和音乐场景使用模拟状态覆盖，不会主动断网、耗尽内存或控制播放器。运行图形检查前请退出已打开的实例，测试期间保持面板焦点，避免系统快捷键冲突或点击落空。

默认窗口测试最后会点击主页右上角的「退出」并等待 macOS 确认进程即将退出。下列命令可单独验证工具栏退出、居民页 ⌘Q、首次巡游和资源占用。它们使用隔离的存档，结束时会自动退出，不改动用户偏好。

~~~sh
APP="dist/桌面背后的世界.app/Contents/MacOS/DesktopWorld"
"$APP" --smoke-test "$PWD/.build/quit-toolbar" --check-toolbar-quit
"$APP" --smoke-test "$PWD/.build/quit-key" --check-quit-key
"$APP" --smoke-test "$PWD/.build/first-run" --check-first-tour
"$APP" --profile "$PWD/.build/usage"
~~~

</details>

## 工程结构

| 模块 | 责任 |
| --- | --- |
| WorldCore | 时钟、寻路、居民记忆、工作、社交、天气、城市成长与存档 |
| WorldArt | 原创像素绘图、地形、地标、小屋、人物、光照与天气动画 |
| MacSignals | 应用、CPU、空闲、Finder、FSEvents、电源、网络、内存压力和音乐状态 |
| DesktopWorld | 透明 NSPanel、SpriteKit 节点与纹理复用、Carbon 快捷键、SwiftUI 菜单栏控制面板 |
| WorldPreview | 离线画面、H.264 巡游视频与应用图标导出，使用与桌面程序相同的模拟和绘图代码 |
