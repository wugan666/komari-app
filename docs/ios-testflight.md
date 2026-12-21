# iOS 签名与 TestFlight 配置

仓库自带的 CI（`.github/workflows/ios.yml`）在推送 `v*` 标签时总会构建一个**未签名 IPA**。
在仓库里配置好下面 4 个 Secrets 后，同一个工作流还会自动**签名并上传 TestFlight**，
之后 iPhone 装 TestFlight 就能安装、自动更新，推送通知和小组件也都能正常用。

整个过程只需要做一次，大约 30 分钟（不算 Apple 审核开发者账号的时间）。

## 0. 前提

- **Apple Developer Program 账号**：个人账号即可，每年 99 美元（国区 688 元）。
  在 iPhone 上用 Apple Developer App 注册最快，审核通常 1–2 天。
- 只走 TestFlight，不上架 App Store。本项目是 GPL-3.0，App Store 的使用条款与 GPL 有冲突，
  TestFlight 内部测试不涉及公开分发，通常没有这个问题。
- 下面用到的 Bundle ID 是 `com.wugan666.komari`。如果你 fork 后要换成自己的，
  需要同时改 Xcode 工程、entitlements 和 `Info.plist` 里的 App Group / Keychain Group。

## 1. 注册标识符

打开 <https://developer.apple.com/account/resources/identifiers/list>：

1. **App Group**：右上角筛选切到 App Groups → `+` → 标识符填 `group.com.wugan666.komari`。
2. **主 App 的 App ID**：`+` → App IDs → App
   - Bundle ID（Explicit）：`com.wugan666.komari`
   - 勾选 **App Groups**（Configure → 选上一步的 Group）和 **Push Notifications**
3. **小组件的 App ID**：`+` → App IDs → App
   - Bundle ID：`com.wugan666.komari.widget`
   - 勾选 **App Groups**（同一个 Group）

记下右上角的 **Team ID**（10 位字母数字，也在 Membership 页面）。

## 2. 在 App Store Connect 建 App 记录

<https://appstoreconnect.apple.com/apps> → `+` → 新建 App：

- 平台：iOS
- 名称：随意，例如 `Komari Monitor`（全球唯一，被占用就换一个）
- 套装 ID：选 `com.wugan666.komari`
- SKU：随意，例如 `komari`

不用填写上架信息，有这个记录 TestFlight 就能用。

## 3. 创建 App Store Connect API 密钥

App Store Connect → 用户和访问 → **集成** → App Store Connect API → 团队密钥 → `+`：

- 名称：例如 `github-ci`
- 访问权限：**Admin**。CI 用 Xcode 自动签名，需要在云端创建证书和描述文件，
  App Manager 权限不够。

创建后记下 **Issuer ID**（页面上方）和 **Key ID**，并下载 `AuthKey_<KeyID>.p8`。
**这个文件只能下载一次**，请备份到安全的地方。

## 4. 设置仓库 Secrets

在自己电脑上运行（需要已登录 `gh`，账号对仓库有管理权限）。
**不要把这些值发到聊天、Issue 或提交里。**

```sh
gh secret set APPLE_TEAM_ID -R wugan666/komari-app --body "<Team ID>"
gh secret set ASC_KEY_ID    -R wugan666/komari-app --body "<Key ID>"
gh secret set ASC_ISSUER_ID -R wugan666/komari-app --body "<Issuer ID>"
gh secret set ASC_KEY_P8    -R wugan666/komari-app < AuthKey_<KeyID>.p8
```

也可以在网页上设置：仓库 → Settings → Secrets and variables → Actions → New repository secret。

检查：`gh secret list -R wugan666/komari-app` 应该列出这 4 个名字。

## 5. 触发构建

两种方式任选：

- **发新版本**：推送 `v*` 标签，CI 会构建、签名并上传 TestFlight。
- **给已有版本补传**：GitHub → Actions → iOS → Run workflow，
  勾选 *Upload to TestFlight*，`release_tag` 填已有的标签（如 `v2.5.0`）。
  不用移动或重打标签。

构建号用的是 CI 运行编号，每次都会递增，不会和之前上传的冲突。

上传成功后，App Store Connect 一般要处理 5–30 分钟，构建才会出现在 TestFlight 里。

## 6. 加测试员并安装

App Store Connect → 你的 App → **TestFlight**：

1. 第一次会询问**出口合规**。本 App 只用系统提供的 HTTPS / TLS 和标准 SSH 加密，
   `Info.plist` 里已经声明 `ITSAppUsesNonExemptEncryption = false`，通常不会再问；
   如果仍然询问，请按你自己的实际情况回答。
2. 内部测试 → `+` 新建群组 → 把自己（以及最多 100 个团队成员）加进去，勾选自动分发。
3. iPhone 上安装 **TestFlight**，用同一个 Apple ID 登录，就能看到 Komari 并安装。

以后每次发新版本，TestFlight 会自动推送更新。

## 7. 推送通知（可选）

签名版 App 才能收到 APNs 推送。还需要在 Komari 主控里配置推送密钥：

1. <https://developer.apple.com/account/resources/authkeys/list> → `+`，
   勾选 **Apple Push Notifications service (APNs)**，下载 `.p8` 并记下 Key ID。
   （这把密钥和第 3 步的 API 密钥不是同一个。）
2. Komari 面板 → 通知 → **iOS 推送**：填 Team ID、Key ID、Bundle ID `com.wugan666.komari`，
   粘贴 `.p8` 的全部内容，打开“启用 iOS 推送”并保存。
3. App 里 设置 → 推送通知 → 注册此设备，允许通知。设备会出现在面板的“已登记设备”里，
   环境（正式 / 开发）由 App 自动上报，TestFlight 版是“正式”。可以在面板上点“发送测试”试一下。

推送需要主控支持 APNs（本项目的主控 3.3.3 及以后）；原版 Komari 主控没有这个功能。

## 常见问题

- **CI 日志显示 "No signing certificate" / "No profiles for ..."**：
  API 密钥权限不是 Admin，或第 1 步的 App ID 没勾选 App Groups / Push Notifications。
- **"No suitable application records were found"**：第 2 步的 App 记录还没建，或套装 ID 选错了。
- **上传成功但 TestFlight 里看不到**：等它处理完；邮箱里如果收到 "ITMS-" 开头的邮件，按邮件里的提示处理。
- **证书数量达到上限**：Apple 限制每种证书的数量。到 Certificates 页面撤销不用的
  Apple Distribution 证书，再重新运行工作流。
- **没有 Mac 也可以**：以上步骤都在网页和 GitHub 上完成，签名在 GitHub 的 macOS 机器上进行。
