# Komari 客户端

[Komari](https://github.com/komari-monitor/komari) 服务器监控客户端，使用 Flutter 编写，一套代码支持 **Android**、**iOS / iPadOS** 和桌面 **Windows / macOS / Linux**。

- 界面基于 [prism_ui](https://github.com/chen08209/prism_ui)，并直接复用了 [FlClash](https://github.com/concord-net/FlClash) 的页面骨架、列表、表单和可编辑仪表盘等组件（均为 GPL-3.0）。
- 功能参考 Android 客户端 [Yanami](https://github.com/icylian/Yanami)（MIT）。
- 配套主控：[wugan666/komari](https://github.com/wugan666/komari)（基于 Komari 1.7）。iOS 推送需要主控 3.3.3 及以上。

## 功能

- 多个面板，三种登录方式：账号密码（支持两步验证，可记住密码，会话过期后自动重新登录）、API Key、游客
- 概览：FlClash 风格的可编辑卡片仪表盘——在线数、实时总网速、流量合计、离线 / 即将到期 / 流量告警、地区与分组统计
- 节点列表：在线状态、CPU / 内存 / 磁盘、实时网速、流量、到期天数；搜索、分组标签；与 FlClash 代理页相同的显示选项——风格（卡片 / 网格 / 列表）、排序、布局（宽松 / 标准 / 紧凑）、尺寸（宽松 / 标准 / 紧凑）、图标样式（国旗 / 地区代码 / 隐藏），以及在线优先、隐藏离线节点
- 节点详情：仪表、实时数据、历史图表（1 小时到 30 天）、按目标分开的延迟图和统计、系统信息；卡片顺序可编辑
- 终端：基于 xterm，带 Esc / Tab / ⇧Tab / Ctrl / Alt / 方向键 / 换行工具栏、字号调节（含双指缩放）、命令片段，断线后自动恢复原会话；粘贴多行前确认
  - 适配 Codex、Claude Code 这类全屏程序：修正了 xterm.dart 的多处转义序列问题，支持同步输出（2026）、模式查询与颜色查询；软键盘弹出 / 收起时尺寸稳定后才调整一次，不再反复重绘
  - tmux 菜单：新建或接入会话、会话与窗口列表、新建 / 切换 / 重命名 / 关闭窗口、分屏、切换 / 放大窗格、滚动查看、一键开启触摸操作，前缀键可选 Ctrl+B / Ctrl+A；全部用按键完成，原版 Komari 也能用
  - 切到其他 App 时保持连接：安卓用前台服务（通知栏显示“终端在后台保持连接”）；iOS 有约 30 秒后台时间，更久时回来自动接回原会话（主控保留 30 分钟，期间命令照常运行）
- SSH 终端：打开是一个空白终端，输入 `ssh root@服务器IP` 就能连上任意服务器 / VPS，不经过 Komari 主控、不需要装 Agent（设置 → 工具，或节点详情 ⋯ → SSH 连接自动填好 IP）
  - 用纯 Dart 的 [dartssh2](https://github.com/TerminalStudio/dartssh2) 实现，各平台一致；支持 `ssh [-p 端口] [-i 密钥] [用户@]主机 [命令]` 的常用写法、密码 / 键盘交互 / 公钥登录、命令历史、Tab 补全
  - 主机指纹与 OpenSSH 相同的处理：首次连接询问 yes/no，之后校验，指纹变化时拒绝连接（`ssh-keygen -R 主机` 删除旧记录）
  - 密钥：`ssh-keygen` 生成 Ed25519，或从剪贴板 / 文件导入（支持加密私钥）；`ssh-copy-id` 一条命令把公钥装到服务器，之后免密登录。私钥存在系统钥匙串，密码从不保存
  - 与节点终端共用工具栏、tmux 菜单、双指缩放和后台保持连接
- 文件管理：浏览、搜索、预览和编辑文本、上传（大文件分块）、下载分享、新建、重命名、移动、复制、删除、权限 / 属主
- 批量命令：多选节点同时执行，按节点查看输出和退出码，历史记录
- 管理：节点编辑与排序、安装命令（Go 版 / Rust 版 Agent）、延迟监测任务、流量周期（配置、校准、重置、日用量）、三网回程
- 通知
  - Android：不依赖谷歌服务，后台大约每 15 分钟检查一次：节点离线 / 恢复、到期前 3 天和 1 天、流量 90% / 100%
  - iOS：由面板通过 APNs 推送；点击通知打开对应节点
- 桌面小组件：Android（在线数、总网速、节点 CPU / 内存）、iOS WidgetKit（可选择面板）
- 电脑版：与平板相同的侧边栏宽屏布局；暂不支持通知和小组件
- 外观：浅色 / 深色 / 跟随系统、主题色、配色风格、液态玻璃效果；简体中文、繁体中文、英文
- 安全：应用锁（指纹 / 面容 / 设备密码，可设离开多久后锁定，开启后最近任务不显示画面）；令牌和密码只存在系统钥匙串 / Keystore，不进系统备份；用 HTTP 连接公网面板时提示明文风险

## 与原版 Komari 的兼容性

App 同时支持 [wugan666/komari](https://github.com/wugan666/komari) 和原版 [komari-monitor/komari](https://github.com/komari-monitor/komari)（建议 1.7.0 及以上）。原版没有的功能会直接提示“当前主控不支持此功能”：

| 功能 | 原版 1.7.0 | 说明 |
| --- | --- | --- |
| 概览、节点、详情、历史、延迟、终端、文件、批量命令、节点管理、延迟任务、流量周期、安卓通知、小组件 | 支持 | |
| SSH 终端 | 支持 | 不经过主控，App 直接连服务器 |
| 三网回程 | 不支持 | 仅 wugan666/komari |
| iOS 推送 | 不支持 | 仅 wugan666/komari 3.3.3+ |
| 生成 Agent 安装命令 | 不支持 | 需要主控提供 Agent 安装包；原版请在网页面板复制 |

更早的原版：1.6.x 没有流量周期，文件只能浏览、上传和下载（预览和编辑需要 1.7.0）；1.4.x 及以前没有文件管理。

## 安装

每个 [Release](https://github.com/wugan666/komari-app/releases) 都附带：

| 文件 | 说明 |
| --- | --- |
| `Komari-<版本>-android-arm64-v8a.apk` | 绝大多数安卓手机选这个 |
| `Komari-<版本>-android-armeabi-v7a.apk` | 老旧 32 位设备 |
| `Komari-<版本>-android-x86_64.apk` | 模拟器 / x86 设备 |
| `Komari-<版本>-android-universal.apk` | 不确定时用这个（体积较大） |
| `Komari-<版本>-ios-unsigned.ipa` | 未签名，可用 AltStore、SideStore、TrollStore 等自签安装 |
| `Komari-<版本>-windows-x64.zip` | Windows 10 / 11，解压后运行 `komari.exe` |
| `Komari-<版本>-macos.dmg` | macOS 12+（Intel 和 Apple 芯片通用），拖入“应用程序” |
| `Komari-<版本>-linux-x64.tar.gz` | 解压后运行 `komari/komari`，需要 GTK 3 和 libsecret（密码保存在系统钥匙环） |

- iOS 签名版通过 **TestFlight** 分发。未签名 IPA 收不到推送，小组件读取凭据也可能受限。
- 安卓收不到通知时，请在系统设置里允许 Komari 后台运行并关闭电池优化。
- macOS 版未签名：第一次打开请在“应用程序”里右键 Komari →“打开”，或运行 `xattr -cr /Applications/Komari.app`。
- Windows 版未签名，SmartScreen 提示时点“更多信息 → 仍要运行”。

## 从源码构建

需要 Flutter 3.50 或更新版本。

```sh
python3 tool/l10n.py      # 合并 lib/l10n/parts/*.json 为 ARB 并生成本地化代码
flutter run               # 连接设备或模拟器调试
flutter analyze && flutter test
```

多语言文本按功能拆在 `lib/l10n/parts/<功能>.json` 中（简体 / 繁体 / 英文），修改后运行 `python3 tool/l10n.py`。

## 发布流程（维护者）

- **Android**：在本机运行 `tool/build_android.sh`，输出到 `build/dist/`，再用 `gh release upload` 上传到 Release。发布签名读取 `KOMARI_KEY_PROPERTIES` 指向的 `key.properties`（默认 `~/.config/komari-app/key.properties`，内容为 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`）；找不到时用 debug 签名。**签名密钥丢失后无法再发布可覆盖安装的更新，请妥善备份。**
- **Linux**：在 `tool/build_android.sh` 之后运行 `tool/build_linux.sh`，把 tar.gz 放进 `build/dist/` 并重算 `SHA256SUMS.txt`。
- **Windows / macOS**：CI（`.github/workflows/desktop.yml`）在推送 `v*` 标签或手动触发时构建，并附加到 Release。
- **iOS**：CI（`.github/workflows/ios.yml`）只在推送 `v*` 标签或手动触发时运行，构建未签名 IPA 并附加到 Release；配置了下面的 Secrets 时还会归档、签名并上传 TestFlight。构建号使用 CI 运行编号。

iOS 首次配置（只需一次）：

1. **注册标识符**（Apple Developer → Certificates, Identifiers & Profiles）：
   - App Group：`group.com.wugan666.komari`
   - App ID `com.wugan666.komari`：勾选 Push Notifications 和 App Groups（选上面的 Group）
   - App ID `com.wugan666.komari.widget`：勾选 App Groups（同一个 Group）
2. **创建 App 记录**：App Store Connect → 我的 App → 新建 App，平台 iOS，套装 ID 选 `com.wugan666.komari`。
3. **创建 App Store Connect API 密钥**：用户和访问 → 集成 → App Store Connect API，角色选 **Admin**（云端自动签名需要创建证书和描述文件）。记下 Issuer ID、Key ID，下载 `AuthKey_<KeyID>.p8`。
4. **设置仓库 Secrets**：

   ```sh
   gh secret set APPLE_TEAM_ID -R wugan666/komari-app --body "<Team ID>"
   gh secret set ASC_KEY_ID    -R wugan666/komari-app --body "<Key ID>"
   gh secret set ASC_ISSUER_ID -R wugan666/komari-app --body "<Issuer ID>"
   gh secret set ASC_KEY_P8    -R wugan666/komari-app < AuthKey_<KeyID>.p8
   ```

5. **APNs 推送密钥**：Keys → 新建，勾选 Apple Push Notifications service (APNs)，下载 `.p8` 并记下 Key ID。然后在 Komari 面板「通知 → iOS 推送」中填写 Team ID、Key ID、Bundle ID（`com.wugan666.komari`）和密钥内容并启用。
6. 打标签发布：`git tag v2.0.0 && git push origin v2.0.0`。

小组件 target 由 `tool/add_ios_widget.rb`（xcodeproj gem）加入 `ios/Runner.xcodeproj`，脚本可重复执行。

## 目录

| 路径 | 内容 |
| --- | --- |
| `lib/api`、`lib/models`、`lib/util` | 主控客户端（JSON-RPC、登录、WebSocket）、数据模型、格式化 |
| `lib/state` | Riverpod 状态：面板与凭据、节点轮询、设置 |
| `lib/features/*` | 各功能页面 |
| `lib/flclash` | 从 FlClash 复用 / 改编的组件（见 `lib/flclash/NOTICE.md`） |
| `third_party/xterm` | 打过补丁的 xterm.dart 4.0.0（MIT，改动见 `third_party/xterm/KOMARI.md`） |
| `lib/features/ssh` | SSH 终端：迷你 shell、行编辑器、ssh 参数解析、密钥与已知主机 |
| `lib/native` | 后台轮询与通知、推送、小组件、深链接 |
| `android/app/src/main/kotlin` | 安卓桌面小组件 |
| `ios/Runner`、`ios/KomariWidget` | APNs / 小组件同步通道；WidgetKit 小组件（Swift） |

## 致谢

- [Komari](https://github.com/komari-monitor/komari)
- [FlClash](https://github.com/concord-net/FlClash) 与 [prism_ui](https://github.com/chen08209/prism_ui)：界面组件（GPL-3.0）
- [Yanami](https://github.com/icylian/Yanami)：功能与交互参考；应用图标也来自 Yanami（MIT）
- [xterm.dart](https://github.com/TerminalStudio/xterm.dart)：终端模拟（MIT，仓库内为修改版）
- [dartssh2](https://github.com/TerminalStudio/dartssh2)：SSH 客户端（MIT）；[pinenacl](https://github.com/ilap/pinenacl-dart)：生成 Ed25519 密钥（MIT）

## 许可证

[GPL-3.0](LICENSE)。本项目包含来自 FlClash 和 prism_ui 的 GPL-3.0 代码，因此整体以 GPL-3.0 发布。
