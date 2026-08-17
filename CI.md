# 用 GitHub Actions 免费构建 iOS App 的操作流程

> 目标：在没有 Mac 的情况下，用 GitHub Actions 的免费 macOS 环境编译代码、并（可选）导出可安装的 .ipa。

## 0. 先搞清两件事（很重要）

1. **「编译验证」= 完全免费、无需 Apple 账号、无需 Mac**：GitHub 会免费在 macOS 环境里把你的 Swift 代码编译成 App，用来验证代码能跑通、排错。任何人现在就能做。
2. **「导出可安装的 .ipa」= 仍需一个 Apple ID**：苹果的签名规则绕不开。装到真机至少需要一个 **Apple ID**（免费即可），且首次要把「证书 + 描述文件」配置成 Secrets 才能在 CI 里签名。

**免费额度**：公共仓库 macOS 构建免费无限制；私有仓库免费账户约 2000 Linux 分钟/月，macOS 按 10 倍折算 ≈ 200 分钟/月（一次构建约 5–10 分钟，够用）。

---

## 一、把代码推到 GitHub（Windows 上做）

你的源码现在在 `D:\Mr.hu\Documents\learn-apk-analysis\artifacts\ios-port\`。要在这个目录初始化 Git 并推到 GitHub：

```bash
# 进入 ios-port 目录（已含 project.yml / .github/ / LearnApp 源码）
cd /d/Mr.hu/Documents/learn-apk-analysis/artifacts/ios-port

git init
git add .
git commit -m "iOS SwiftUI project"

# 在 github.com 新建一个空仓库（例如 learn-ios），然后：
git remote add origin https://github.com/你的用户名/learn-ios.git
git branch -M main
git push -u origin main
```

> 建议仓库设为 **Public（公开）**，这样 macOS 构建免费无限制。代码里没有敏感信息（a_bogus 算法是公开的逆向资料）。

---

## 二、跑「编译验证」（现在就做，零门槛）

推送后，GitHub 会自动触发一次构建（push 到 main）。也可以手动触发：

1. 仓库页 → **Actions** 标签
2. 左侧选 **Build iOS App** → 右侧 **Run workflow**
3. `signing` 保持不勾选 → 点 **Run workflow**

跑完后：
- 构建成功 ✅ = 你的 Swift 代码语法正确、能编译成 iOS App（这一步会顺带查出我写的代码里可能有的小错误，有报错把日志发我，我改）。
- 产物里会有一个 **LearnApp-app**（.app 目录），可下载作为「代码确实编译通过」的证据。

---

## 三、导出可安装的 .ipa（需要 Apple ID）

### 3.1 准备签名材料（一次性，需要一次 Mac 或云 Mac）

1. **注册设备 UDID**：把你的 iPhone 连到电脑，`Xcode → Window → Devices` 里能看到 UDID；或免费 Apple ID 首次在 Xcode 上跑一次会自动注册。
2. **创建证书 + 描述文件**：
   - 付费账号（$99/年）：在 [developer.apple.com](https://developer.apple.com) 创建 iOS Development 证书 + 一个 Development Provisioning Profile（含你的设备 UDID + 本 App 的 Bundle ID `com.learn.app`）。
   - 免费账号：在 Xcode 里 `Signing & Capabilities` 勾选自动签名跑一次真机，然后在「钥匙串访问」导出证书，在 Xcode 里找到生成的描述文件。
3. **导出成 Base64**（在 Mac 终端或任意环境）：
   ```bash
   # 证书（.p12）
   base64 -i cert.p12 -o cert.txt        # 内容放进 Secret BUILD_CERTIFICATE_BASE64
   # 描述文件（.mobileprovision）
   base64 -i app.mobileprovision -o pp.txt  # 内容放进 Secret BUILD_PROVISION_PROFILE_BASE64
   ```

### 3.2 配置 GitHub Secrets

仓库页 → **Settings → Secrets and variables → Actions → New repository secret**，添加 5 个：

| Secret 名 | 内容 |
|-----------|------|
| `BUILD_CERTIFICATE_BASE64` | 证书 .p12 的 Base64 |
| `P12_PASSWORD` | .p12 导出时设的密码 |
| `BUILD_PROVISION_PROFILE_BASE64` | 描述文件的 Base64 |
| `DEVELOPMENT_TEAM` | 你的 Team ID（如 `A1B2C3D4E5`） |
| `KEYCHAIN_PASSWORD` | 随便设一个（如 `ci-keychain-pwd`） |

### 3.3 改一处 Team ID

把 `ExportOptions.plist` 里的 `YOUR_TEAM_ID` 替换成你的真实 Team ID，提交推送。

### 3.4 触发签名构建

Actions → **Build iOS App** → **Run workflow** → **勾选 signing** → Run。

跑完在 **LearnApp-ipa** 产物里下载 `.ipa`。

---

## 四、安装到 iPhone（侧载）

拿到 .ipa 后，二选一：

- **最简单**：`爱思助手 / iMazing / 牛蛙助手` 之类的 Windows 工具，直接导入 .ipa 安装到已注册设备。
- **命令行**：需要装 `Apple Mobile Device Support` 后配合工具，或用 [AltStore](https://altstore.io)（免费，但每 7 天需在同一 WiFi 下自动重签）。

> ⚠️ 免费 Apple ID 的签名**有效期 7 天**，到期需重新构建/重签。付费账号 1 年。

---

## 五、附：文件清单

| 文件 | 作用 |
|------|------|
| `project.yml` | XcodeGen 配置，CI 里用它自动生成 `.xcodeproj`（也解决了「没有 Xcode 建工程」的问题） |
| `.github/workflows/ios-build.yml` | 构建流水线（编译验证 + 可选签名导出） |
| `ExportOptions.plist` | 导出 .ipa 的配置（改 Team ID 即可） |
| `LearnApp/` | 上一步交付的完整 Swift 源码 |

## 六、常见问题

- **编译报错**：把 Actions 日志里 `error:` 的行发我，我来改 Swift 代码。
- **签名报错（Provisioning profile doesn't match / No signing certificate）**：Bundle ID、Team ID、设备 UDID 三者没对齐，回到 3.1 核对。
- **a_bogus / 接口取不到数据**：属抖音风控或 JSON key 需微调，对照 App 打印的 `[API]` 原始响应改 `CodingKeys`。
