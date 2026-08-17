# Learn App — iOS 移植规格说明书 (Porting Spec)

> 来源：`learn-apk-analysis` 项目反编译产物（apktool + jadx）
> 目标：将 `com.fuck.learn`（抖音粉丝团/直播人气查询工具）完整复刻为 iOS 原生 App（SwiftUI + Swift）
> 用途：仅自测，无需上架审核
> 生成时间：2026-08-17

---

## 1. 应用概览

| 项目 | 内容 |
|------|------|
| 包名 | `com.fuck.learn` |
| 版本 | 2.0.0 (versionCode 20000)，minSdk 26 / targetSdk 36 |
| 功能 | 查询抖音用户的**粉丝团信息**、监控主播**直播人气** |
| 页面 | 2 个主界面 + 「添加主播」弹窗 |
| 技术栈(原) | Kotlin + Jetpack Compose + Retrofit/OkHttp + Gson + Room + MMKV + Rhino(JS引擎) |

**两个主界面：**
1. **粉丝团信息**（`QueryFansClubInfoActivity`）：输入主播/用户链接 → 解析用户昵称/头像/IP → 逐个主播查询该用户是否加入粉丝团及其等级
2. **直播人气**（`QueryLivePeopleActivity`）：对已保存的主播列表轮询直播人气（在线人数/访问量），支持自动刷新

---

## 2. 反爬签名机制（移植的核心难点，已探明）

### 2.1 Cookie 获取（ttwid / __ac_nonce / __ac_signature）

原 Android 实现（`DouyinParamUtils`）：
1. 用一个**隐藏 WebView** 加载 `https://www.douyin.com`
2. 抖音页面的 JS 会种下 3 个 cookie：`ttwid`、`__ac_nonce`、`__ac_signature`
3. 从 WebView 的 CookieManager 取出这 3 个 cookie，存到 MMKV
4. 请求时拼成 `Cookie: ttwid=...; __ac_nonce=...; __ac_signature=...`
5. 刷新策略：cookie 为空或距上次刷新 > **30 天**（`2592000000ms`）才重新获取；20 秒超时

**iOS 对应方案：**
- 用 **WKWebView**（隐藏）加载 `www.douyin.com`
- 从 `WKHTTPCookieStorage` / `WKWebsiteDataStore` 读取这 3 个 cookie
- 存到 `UserDefaults`
- 等价实现 30 天刷新 + 20s 超时逻辑

> ⚠️ 关键：这 3 个 cookie 是抖音风控指纹，必须由真实浏览器环境生成，不能凭空伪造。

### 2.2 a_bogus 签名（仅作用于「房间信息」接口）

原实现（`DouyinSignUtils.getABogusUrl`）：
1. 生成 `msToken`：107 位随机字母数字（`SecureRandom`）
2. 取请求 URL 的 query 部分
3. 用 Rhino 执行 assets 里的 `getABogus.js`，调用 `getABogus(query, userAgent)` 得到 `a_bogus`
4. 拼回：`原URL + "&msToken=" + urlEncode(msToken) + "&a_bogus=" + urlEncode(a_bogus)`

**iOS 对应方案：**
- 用 **JavaScriptCore**（`JSContext`）加载同一份 `getABogus.js`（已提取到 `artifacts/ios-port/getABogus.js`）
- `msToken` 用 `SecRandomCopyBytes` 生成
- `getABogus.js` 是**纯 JS 算法（RC4 变体 + 固定盐）**，无 DOM 依赖，JSContext 可直接跑

### 2.3 ac_signature（死代码，无需移植）

`getAcSignature.js`（325 行）在 `com.fuck.learn` 中**没有任何调用点**——`DouyinSignUtils.getAcSignature()` 是死代码。真正的 `__ac_signature` cookie 来自 WebView（见 2.1）。移植时可忽略。

### 2.4 请求头

| Header | 值 |
|--------|-----|
| `User-Agent` | `Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/116.0.5845.97 Safari/537.36 Core/1.116.567.400 QQBrowser/19.7.6764.400` |
| `Cookie` | 2.1 拼出的 cookie 串（按需加） |

> 注：UA 是**写死的 PC 浏览器 UA**，iOS 上必须原样带上（不能暴露 iOS 原生 UA）。

---

## 3. API 接口清单（6 个）

Base URL：`https://live.douyin.com/`（Retrofit）

### 3.1 用户主页（返回 HTML）
```
GET https://www.douyin.com/user/{sec_uid}
Header: Cookie
```
返回：HTML 页面，内含 JSON（`RENDER_DATA`），用正则提取昵称/头像/IP。

### 3.2 粉丝团信息
```
GET https://live.douyin.com/webcast/user/profile/
Query:
  cookie        → Header "Cookie"
  aid           = "6383"
  device_platform = "web"
  sec_target_uid  = 目标用户 secUid
  sec_anchor_id   = 主播 secUid
```
返回 JSON → `FansClubInfoBean`。

### 3.3 直播信息
```
GET https://webcast.amemv.com/webcast/room/reflow/info/
Query:
  live_id  = "1"（默认）
  app_id   = "6383"
  room_id  = 房间 id
```
返回 JSON → `LiveInfoBean`。

### 3.4 房间信息（⚠️ 需要 a_bogus 签名）
```
GET https://live.douyin.com/webcast/room/web/enter/
Query:
  aid            = "6383"
  app_name       = "douyin_web"
  live_id        = "1"
  device_platform= "web"
  language       = "zh-CN"
  browser_language = "zh-CN"
  browser_platform = "Win32"
  browser_name     = "Chrome"
  browser_version  = "125.0.0.0"
  web_rid          = 主播的 web_rid
Header: Cookie
→ URL 会追加 &msToken=...&a_bogus=...（SignatureInterceptor 处理）
```
返回 JSON → `LiveRoomIdInfoBean`（含 `enterRoomId`、`title` 等）。

### 3.5 批量获取 web_rid
```
GET https://live.douyin.com/webcast/web/get_web_rids/
Query: anchor_ids = 主播 uid（逗号分隔）
```
返回 JSON → `LiveWebRidsInfoBean`。

### 3.6 通用 GET
```
GET {任意 URL}
```
用于抓取任意网页内容。

---

## 4. HTML 解析正则（用户主页）

原代码用正则从 `www.douyin.com/user/{sec_uid}` 的 HTML 中提取 3 个字段：

| 字段 | 正则（原始，含转义） | 语义 |
|------|----------------------|------|
| 昵称 | `\\"nickname\\":\\"(.*?)\\"` | `"nickname":"(.*?)"` |
| 头像 | `\\"avatar300Url\\":\\"(.*?)\\"` | `"avatar300Url":"(.*?)"` |
| IP 属地 | `\\"ipLocation\\":\\"IP属地：(.*?)\\"` | `"ipLocation":"IP属地：(.*?)"` |

> Swift 用 `NSRegularExpression` 或直接 `JSONSerialization`（若能把 HTML 内嵌 JSON 抠出来）实现。原实现是纯字符串正则，iOS 可照搬正则。

---

## 5. 数据模型

### 5.1 本地数据库（Room → SwiftData/CoreData）

| 表 | 字段 | 说明 |
|----|------|------|
| `StreamerForFansClub` | avatarUrl, displayOrder, nickname, secUid | 粉丝团页面的主播列表 |
| `StreamerForLive` | avatarUrl, displayOrder, nickname, secUid, **uid**, **webRids** | 直播人气页面的主播列表（多了 uid/webRids） |
| `HistoryForFansClub` | url(主键), nickname | 粉丝团查询历史记录 |

### 5.2 UI 展示模型

**用户信息（粉丝团页顶部）** `UiUserInfoItem`：
`account, avatarUrl, consumeMax, consumeMin, follower, following, ip, level, mystery, nickname, skinBgUrl, skinUrl`

**粉丝团条目** `UiFansClubItem`：
`avatarUrl, level, levelUrl, nickname, star, state, vip, vipUrl`

**直播人气条目** `LiveRankItem`：
`message, prompts, streamer, userCount, userCountDiff, visits, visitsDiff`

### 5.3 响应模型（仅保留 UI 实际用到的字段）

由于抖音 API 响应体极大（数百字段），iOS 端 **只声明用到的字段**（JSONDecoder 会忽略未知字段），关键字段：

- `FansClubInfoBean` → 取：`data.user.nickname`、`data.user.fansclub.level/clubName/status` 等
- `LiveInfoBean` → 取：`data.room.user_count_str`、`data.room.visits`、`data.room.title` 等
- `LiveRoomIdInfoBean` → 取：`data.data[0].enterRoomId`、`data.data[0].title` 等

---

## 6. 页面交互逻辑

### 6.1 粉丝团信息页
1. 输入主播/用户链接 → `getSecUid(input)` 解析出 `sec_uid`（`DouyinUrlUtils`，支持完整链接或短链/口令）
2. 刷新 cookie → `getDouyinUserProfile(cookie, secUid)` 拿 HTML → 正则提取 昵称/头像/IP
3. 遍历 `StreamerForFansClub` 列表，逐个调 `getFansClubInfo(cookie, aid, "web", userSecUid, streamerSecUid)`
4. 汇总为 `UiFansClubItem` 列表展示；查询结果存入 `HistoryForFansClub`
5. 支持停止查询（取消协程）、删除历史

### 6.2 直播人气页
1. 对每个 `StreamerForLive`：刷新 cookie → `getLiveRoomIdInfo`（带 a_bogus）→ `getLiveInfo`（live_id/app_id/room_id）
2. 计算 `userCount`、`visits` 及相对上一次的 `Diff`
3. 支持**自动刷新**（开关 + 间隔秒数，默认 1 秒，可 ± 调整）
4. 轮询触发：`refreshTrigger`（时间戳）变化即重载

### 6.3 添加主播弹窗
1. 输入链接 → `getSecUid` → 抓主页拿昵称/头像
2. 直播页额外调 `getLiveWebRidsInfo(anchor_ids)` 解析 `webRid`（后续 `getLiveRoomIdInfo` 需要）
3. 写入对应 DB 表

---

## 7. Android → iOS 技术映射表

| 原 Android | iOS 对应 |
|-----------|---------|
| Rhino 跑 `getABogus.js` | JavaScriptCore (`JSContext`) 跑同一 JS |
| WebView 获取 cookie | WKWebView + WKHTTPCookieStorage |
| Retrofit + OkHttp + 拦截器 | URLSession + 自定义请求构造（或 Alamofire） |
| Gson | Codable + JSONDecoder |
| Room | SwiftData（或 CoreData / GRDB） |
| MMKV | UserDefaults（存 cookie） |
| Jetpack Compose | SwiftUI |
| ViewModel + StateFlow | ObservableObject / @Observable + Combine |
| 协程 + 轮询 | async/await + Timer/AsyncSequence |

---

## 8. 移植步骤建议

1. **签名层**：JSContext 加载 `getABogus.js`，实现 `getABogus(query, ua)` + `msToken` 生成；WKWebView 实现 cookie 获取。
2. **网络层**：URLSession 封装 6 个接口 + 统一 header（UA/Cookie）+ a_bogus 注入。
3. **数据层**：SwiftData 建 3 个实体；Cookie 存 UserDefaults。
4. **UI 层**：SwiftUI 两页 + 添加主播弹窗，文案沿用中文版。
5. **真机联调**：Mac + Xcode，用 Apple ID（免费）签名侧载，验证 a_bogus 与 cookie 在 iOS 生效、数据正常返回。

---

## 9. 风险与注意事项

- **风控风险**：抖音 a_bogus/cookie 属于反爬机制，可能随版本更新；`getABogus.js` 若失效需重新抓取。仅自测用途。
- **硬前提**：iOS 构建必须 **macOS + Xcode**，Windows 无法编译 iOS App。
- **UA 固定**：必须用 PC 浏览器 UA，否则请求可能被风控。
- **Cookie 有效期**：30 天刷新一次；若接口开始报错，先强制刷新 cookie。
- **a_bogus 覆盖范围**：仅 `web/enter` 一个接口需要；其余接口只需 Cookie。

---

## 附：已提取的可复用资产

- `artifacts/ios-port/getABogus.js`（434 行，a_bogus 算法，直接打进 iOS 资源）
- `artifacts/ios-port/getAcSignature.js`（325 行，死代码，无需移植）
