import Foundation

/// 全局常量（对应 Android 端写死的值）
enum Douyin {
    /// 固定 PC 浏览器 UA（必须原样带上，不能暴露 iOS 原生 UA）
    static let userAgent = "Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/116.0.5845.97 Safari/537.36 Core/1.116.567.400 QQBrowser/19.7.6764.400"

    static let baseURL = "https://live.douyin.com/"

    // 通用查询参数默认值
    static let aid = "6383"
    static let devicePlatform = "web"
    static let appName = "douyin_web"
    static let liveId = "1"
    static let language = "zh-CN"
    static let browserPlatform = "Win32"
    static let browserName = "Chrome"
    static let browserVersion = "125.0.0.0"

    // 用户主页 HTML 解析正则（与 Android 端一致）
    static let nicknameRegex = #""nickname":"(.*?)""#
    static let avatarRegex = #""avatar300Url":"(.*?)""#
    static let ipRegex = #""ipLocation":"IP属地：(.*?)""#
}
