import Foundation

/// 抖音接口客户端 —— 对应 Android 的 ApiService + RetrofitClient
final class APIClient {
    static let shared = APIClient()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        return URLSession(configuration: cfg)
    }()

    private func get(_ urlString: String, cookie: String? = nil) async throws -> Data {
        guard let url = URL(string: urlString) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        req.setValue(Douyin.userAgent, forHTTPHeaderField: "User-Agent")
        if let cookie { req.setValue(cookie, forHTTPHeaderField: "Cookie") }

        let (data, resp) = try await session.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
            throw APIError.http(code: http.statusCode)
        }
        // 打印原始响应，便于首次联调核对 JSON 结构（对应 Android 的 HttpLoggingInterceptor）
        if let s = String(data: data, encoding: .utf8) {
            print("[API] \(urlString)\n\(s.prefix(1500))")
        }
        return data
    }

    // MARK: - 3.1 用户主页（返回 HTML，正则提取昵称/头像/IP）
    func fetchUserProfileHTML(secUid: String, cookie: String) async throws -> String {
        let url = "https://www.douyin.com/user/\(secUid)"
        let data = try await get(url, cookie: cookie)
        return String(data: data, encoding: .utf8) ?? ""
    }

    // MARK: - 3.2 粉丝团信息
    func fetchFansClubInfo(cookie: String, targetSecUid: String, anchorSecUid: String) async throws -> FansClubResponse {
        var comps = URLComponents(string: Douyin.baseURL + "webcast/user/profile/")!
        comps.queryItems = [
            .init(name: "aid", value: Douyin.aid),
            .init(name: "device_platform", value: Douyin.devicePlatform),
            .init(name: "sec_target_uid", value: targetSecUid),
            .init(name: "sec_anchor_id", value: anchorSecUid),
        ]
        let data = try await get(comps.url!.absoluteString, cookie: cookie)
        return try JSONDecoder().decode(FansClubResponse.self, from: data)
    }

    // MARK: - 3.3 直播信息
    func fetchLiveInfo(roomId: String) async throws -> LiveInfoResponse {
        var comps = URLComponents(string: "https://webcast.amemv.com/webcast/room/reflow/info/")!
        comps.queryItems = [
            .init(name: "live_id", value: Douyin.liveId),
            .init(name: "app_id", value: Douyin.aid),
            .init(name: "room_id", value: roomId),
        ]
        let data = try await get(comps.url!.absoluteString)
        return try JSONDecoder().decode(LiveInfoResponse.self, from: data)
    }

    // MARK: - 3.4 房间信息（⚠️ 需要 a_bogus 签名）
    func fetchLiveRoomId(cookie: String, webRid: String) async throws -> LiveRoomIdResponse {
        var comps = URLComponents(string: Douyin.baseURL + "webcast/room/web/enter/")!
        comps.queryItems = [
            .init(name: "aid", value: Douyin.aid),
            .init(name: "app_name", value: Douyin.appName),
            .init(name: "live_id", value: Douyin.liveId),
            .init(name: "device_platform", value: Douyin.devicePlatform),
            .init(name: "language", value: Douyin.language),
            .init(name: "browser_language", value: Douyin.language),
            .init(name: "browser_platform", value: Douyin.browserPlatform),
            .init(name: "browser_name", value: Douyin.browserName),
            .init(name: "browser_version", value: Douyin.browserVersion),
            .init(name: "web_rid", value: webRid),
        ]
        let raw = comps.url!.absoluteString
        let signed = ABogusSigner.signedURL(raw, userAgent: Douyin.userAgent)
        let data = try await get(signed, cookie: cookie)
        return try JSONDecoder().decode(LiveRoomIdResponse.self, from: data)
    }

    // MARK: - 3.5 批量 web_rid
    func fetchWebRids(anchorIds: String) async throws -> WebRidsResponse {
        var comps = URLComponents(string: Douyin.baseURL + "webcast/web/get_web_rids/")!
        comps.queryItems = [.init(name: "anchor_ids", value: anchorIds)]
        let data = try await get(comps.url!.absoluteString)
        return try JSONDecoder().decode(WebRidsResponse.self, from: data)
    }

    // MARK: - 3.6 通用 GET
    func fetchURLContent(_ urlString: String) async throws -> String {
        let data = try await get(urlString)
        return String(data: data, encoding: .utf8) ?? ""
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case http(code: Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "无效的链接"
        case .http(let code): return "请求失败（HTTP \(code)）"
        }
    }
}
