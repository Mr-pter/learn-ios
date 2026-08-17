import Foundation
import JavaScriptCore

/// a_bogus 签名器 —— 用 JavaScriptCore 直接跑原 Android 的 getABogus.js
final class ABogusSigner {
    static let shared = ABogusSigner()

    private let context = JSContext()

    private init() {
        guard let url = Bundle.main.url(forResource: "getABogus", withExtension: "js"),
              let script = try? String(contentsOf: url, encoding: .utf8) else {
            print("[ABogusSigner] 未找到 getABogus.js，请确认已加入 target 资源")
            return
        }
        context?.evaluateScript(script)
    }

    /// 生成 107 位随机字母数字 msToken（原版用 SecureRandom）
    static func msToken(length: Int = 107) -> String {
        let chars = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
        var token = ""
        for _ in 0..<length {
            if let c = chars.randomElement() { token.append(c) }
        }
        return token
    }

    /// 计算 a_bogus
    func aBogus(query: String, userAgent: String) -> String? {
        guard let fn = context?.objectForKeyedSubscript("getABogus") else { return nil }
        return fn.call(withArguments: [query, userAgent])?.toString()
    }

    /// 对 URL 追加 msToken + a_bogus（完整复刻 Android 的 getABogusUrl 逻辑）
    static func signedURL(_ rawURL: String, userAgent: String) -> String {
        let ms = msToken()
        let combined = rawURL + "&msToken=" + ms

        // 取 ? 之后的 query 串；若 query 里还有 ? 则取最后一个 ? 之后
        var query = ""
        let parts = combined.components(separatedBy: "?")
        if parts.count > 1 {
            query = parts[1]
            if query.contains("?") {
                query = query.components(separatedBy: "?").last ?? query
            }
        }

        let bogus = ABogusSigner.shared.aBogus(query: query, userAgent: userAgent) ?? ""

        let msEncoded = ms.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ms
        let bogusEncoded = bogus.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? bogus
        return rawURL + "&msToken=" + msEncoded + "&a_bogus=" + bogusEncoded
    }
}
