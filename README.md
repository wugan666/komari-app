# Komari iOS

[Komari](https://github.com/komari-monitor/komari) 服务器监控的 iPhone / iPad 客户端，使用 SwiftUI 编写。界面和功能参考了 Android 客户端 [Yanami](https://github.com/icylian/Yanami)（MIT）。

配套主控：[wugan666/komari](https://github.com/wugan666/komari)（基于 Komari 1.7）。APNs 推送需要主控 3.3.3 及以上。

## 功能

- 多个面板，三种登录方式：账号密码（支持两步验证，可记住密码以便会话过期后自动登录）、API Key、游客
- 节点列表：在线状态、CPU / 内存 / 磁盘、实时网速、流量配额、到期提醒；支持搜索、分组筛选、排序
- 节点详情：仪表盘、CPU / 内存 / 网络 / 负载 / 连接数 / 磁盘历史图表，按目标分开的延迟图和丢包统计，系统信息
- 终端：基于 SwiftTerm，带 Esc / Tab / Ctrl / 方向键工具栏、字号调节、命令片段，断线后可重连原会话
- 文件管理：浏览、预览和编辑文本、上传（支持分块）、下载、重命名、移动、复制、删除、权限
- 批量命令：选择多个节点同时执行，按节点查看输出和退出码
- 管理：添加、编辑、删除和排序节点，生成安装命令（Go 版 / Rust 版 Agent），延迟监测任务
- 流量周期与三网回程
- 桌面小组件（小 / 中 / 大），可选择面板
- APNs 推送：离线、到期、流量等告警直接推送到手机，点击打开对应节点
- iPad 分栏布局；简体中文、繁体中文、英文

## 安装

- **TestFlight**：签名版本通过 TestFlight 分发。
- **未签名 IPA**：每个 [Release](https://github.com/wugan666/komari-ios/releases) 都附带 `Komari-<版本>-unsigned.ipa`，可用 AltStore、SideStore、TrollStore 等工具自签安装。未签名版本收不到推送，小组件读取凭据也可能受限。

## 从源码构建

需要 Xcode 16 或更新版本和 [XcodeGen](https://github.com/yonaskolb/XcodeGen)：

```sh
brew install xcodegen
xcodegen generate
open Komari.xcodeproj
```

## 发布流程（维护者）

CI（`.github/workflows/ios.yml`）在每次推送时运行单元测试并构建未签名 IPA。推送 `v*` 标签时会创建 GitHub Release；如果配置了下面的 Secrets，还会归档、签名并上传到 TestFlight。手动运行 workflow 并勾选 *Upload to TestFlight* 也会上传。

首次配置（只需一次）：

1. **注册标识符**（Apple Developer → Certificates, Identifiers & Profiles）：
   - App Group：`group.com.wugan666.komari`
   - App ID `com.wugan666.komari`：勾选 Push Notifications 和 App Groups（选上面的 Group）
   - App ID `com.wugan666.komari.widget`：勾选 App Groups（同一个 Group）
2. **创建 App 记录**：App Store Connect → 我的 App → 新建 App，平台 iOS，套装 ID 选 `com.wugan666.komari`。
3. **创建 App Store Connect API 密钥**：用户和访问 → 集成 → App Store Connect API，角色选 **Admin**（云端自动签名需要创建证书和描述文件）。记下 Issuer ID、Key ID，下载 `AuthKey_<KeyID>.p8`。
4. **设置仓库 Secrets**（需要仓库管理员权限）：

   ```sh
   gh secret set APPLE_TEAM_ID -R wugan666/komari-ios --body "<Team ID>"
   gh secret set ASC_KEY_ID    -R wugan666/komari-ios --body "<Key ID>"
   gh secret set ASC_ISSUER_ID -R wugan666/komari-ios --body "<Issuer ID>"
   gh secret set ASC_KEY_P8    -R wugan666/komari-ios < AuthKey_<KeyID>.p8
   ```

5. **APNs 推送密钥**：Certificates, Identifiers & Profiles → Keys → 新建，勾选 Apple Push Notifications service (APNs)，下载 `.p8` 并记下 Key ID。然后在 Komari 面板「通知 → iOS 推送」中填写 Team ID、Key ID、Bundle ID（`com.wugan666.komari`）和密钥内容并启用。
6. 打标签发布：`git tag v1.0.0 && git push origin v1.0.0`。构建号使用 CI 运行编号，每次自动递增。

## 致谢

- [Komari](https://github.com/komari-monitor/komari)
- [Yanami](https://github.com/icylian/Yanami)：界面与交互参考
- [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm)：终端模拟

## 许可证

MIT
