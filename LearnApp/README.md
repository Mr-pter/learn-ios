# Learn App — iOS 版（SwiftUI 工程源码）

将 Android 版抖音「粉丝团信息 / 直播人气」查询工具完整复刻的 iOS 原生工程源码。
**已含全部 Swift 源码，拿到任意 Mac 上按下面步骤即可编译运行。**

> 仅自测用途，无需上架。

## 环境要求

- macOS + Xcode 15 或更高（`@Observable` 需 Xcode 15）
- iOS 17.0 及以上（`SwiftData` / `@Observable` 需要 iOS 17）
- 一个 Apple ID（免费即可，用于真机签名）

## 目录结构

```
LearnApp/
└── LearnApp/
    ├── LearnApp.swift              # App 入口 + ModelContainer
    ├── Models/
    │   ├── Models.swift            # SwiftData 实体（3 张表）
    │   └── APIResponseModels.swift # 抖音接口 Codable 响应模型
    ├── Networking/
    │   ├── Constants.swift         # UA / 端点默认参数 / 解析正则
    │   ├── APIClient.swift         # 6 个接口的 URLSession 封装
    │   ├── CookieManager.swift     # WKWebView 获取 ttwid/__ac_nonce/__ac_signature
    │   └── LinkParser.swift        # sec_uid 解析 + HTML 正则提取
    ├── Signing/
    │   └── ABogusSigner.swift      # JavaScriptCore 跑 getABogus.js
    ├── ViewModels/
    │   ├── FansClubViewModel.swift
    │   └── LiveViewModel.swift
    ├── Views/
    │   ├── ContentView.swift       # Tab 容器
    │   ├── FansClubView.swift      # 粉丝团信息页
    │   ├── LiveView.swift          # 直播人气页
    │   └── AddStreamerSheet.swift  # 添加主播弹窗
    └── Resources/
        └── getABogus.js            # a_bogus 签名脚本（原样复用）
```

## 构建步骤

1. **新建工程**：Xcode → File → New → Project → iOS → App，命名 `LearnApp`，Interface 选 **SwiftUI**，Language 选 **Swift**，勾选 **Use SwiftData**，Deployment Target 选 **17.0**。

2. **导入源码**：把本目录 `LearnApp/` 下的所有 `.swift` 文件（`Models`、`Networking`、`Signing`、`ViewModels`、`Views` 五个子目录及 `LearnApp.swift`）拖入 Xcode 工程（勾选 Copy items if needed、添加到 target）。可先删掉模板自带的 `ContentView.swift`/`Item.swift` 避免冲突。

3. **添加 JS 资源**：把 `Resources/getABogus.js` 拖入工程，**务必勾选 target membership**（或确认它在 Build Phases → Copy Bundle Resources 里）。否则 `ABogusSigner` 找不到该文件，a_bogus 签名为空。

4. **真机签名**：选中 target → Signing & Capabilities → 勾选 Automatically manage signing → Team 选你的 Apple ID → 修改 Bundle Identifier 为唯一值（如 `com.yourname.learn`）。

5. **运行**：选择你的真机，⌘R。免费 Apple ID 签名有效期 7 天，到期在 Xcode 里重跑一次即可续签。

## 联调注意事项（重要）

- **首次运行**：App 会先用隐藏 WKWebView 打开 `www.douyin.com` 获取 cookie，可能需要几秒，属正常。
- **JSON 结构核对**：`APIResponseModels.swift` 里的响应模型依据反编译的 `@SerializedName` 注解重建，字段 key 已集中在各 `CodingKeys` 枚举。若某字段取不到，运行 App 时控制台会打印每个接口的**原始 JSON**（`[API]` 前缀），对照真实响应微调 key 即可，改动只落在枚举里。
- **`AddStreamerSheet` 直播模式**：`anchor_ids` 的取值标了 `TODO`，需联调确认（原 Android 用主播的 `uid`，可能不是 `sec_uid`）。
- **风控**：`a_bogus` / cookie 属抖音反爬，可能随抖音更新失效；失效时需重新抓取最新 `getABogus.js`。仅限自测。

## 与原 Android 版的对应关系

| Android | iOS |
|---------|-----|
| `DouyinSignUtils` (Rhino) | `ABogusSigner` (JavaScriptCore) |
| `DouyinParamUtils` (WebView 取 cookie) | `CookieManager` (WKWebView) |
| `ApiService` + Retrofit | `APIClient` (URLSession) |
| `DouyinUrlUtils` | `LinkParser` |
| Room 三表 | `Models.swift` (SwiftData) |
| Compose 两页 | `FansClubView` / `LiveView` (SwiftUI) |
