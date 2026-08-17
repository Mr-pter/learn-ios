import Foundation

/// 抖音链接解析工具（对应 DouyinUrlUtils + HTML 正则提取）
enum DouyinLinkParser {

    /// 从输入中解析 sec_uid
    static func extractSecUid(_ raw: String) async throws -> String {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { throw APIError.invalidURL }

        // 1) 直接是 sec_uid（形如 MS4wLjAB...）
        if t.range(of: #"^MS4wLj[A-Za-z0-9]+$"#, options: .regularExpression) != nil {
            return t
        }
        // 2) 完整链接 /user/{sec_uid}
        if let r = t.range(of: #"/user/([^/?#]+)"#, options: .regularExpression) {
            return String(t[r].dropFirst("/user/".count))
        }
        // 3) sec_uid 查询参数
        if let r = t.range(of: #"sec_uid=([^&]+)"#, options: .regularExpression) {
            return String(t[r].dropFirst("sec_uid=".count))
        }
        // 4) 短链/口令：抓取内容，从重定向后的 HTML 里提取 sec_uid
        let html = try await APIClient.shared.fetchURLContent(t)
        if let r = html.range(of: #"sec_uid["']?\s*[:=]\s*["']([A-Za-z0-9]+)["']"#, options: .regularExpression) {
            return String(html[r]).filter { $0.isLetter || $0.isNumber }
        }
        throw APIError.invalidURL
    }

    /// 正则提取 HTML 中的单个字段（捕获组 1）
    static func match(_ pattern: String, in html: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let r = Range(m.range(at: 1), in: html) else { return "" }
        return String(html[r])
    }
}
