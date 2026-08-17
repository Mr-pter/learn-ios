import Foundation
import SwiftData
import Observation

// MARK: - 展示模型（对应 Android 的 UiState item 类）

struct UserInfoDisplay {
    var nickname: String = ""
    var account: String = ""
    var avatarUrl: String = ""
    var ip: String = ""
    var level: String = ""
    var follower: Int = 0
    var following: Int = 0
    var consumeMin: Int = 0
    var consumeMax: Int = 0
    var mystery: Bool = false
}

struct FansClubItemDisplay: Identifiable {
    let id = UUID()
    var nickname: String = ""
    var avatarUrl: String = ""
    var level: String = ""
    var star: String = ""
    var vip: String = ""
    var state: Int = 0
}

// MARK: - 粉丝团信息 ViewModel（对应 QueryFansClubInfoViewModel）

@Observable
@MainActor
final class FansClubViewModel {
    var input = ""
    var isLoading = false
    var errorMessage: String?
    var userInfo: UserInfoDisplay?
    var items: [FansClubItemDisplay] = []

    private let api = APIClient.shared

    /// 查询入口
    func query(streamers: [StreamerForFansClub], context: ModelContext) async {
        isLoading = true
        errorMessage = nil
        userInfo = nil
        items = []
        defer { isLoading = false }

        do {
            let secUid = try await DouyinLinkParser.extractSecUid(input)

            // 确保 cookie
            let ok = await CookieManager.shared.ensureCookie()
            guard ok, let cookie = CookieManager.shared.cookieHeader else {
                errorMessage = "获取 Cookie 失败"
                return
            }

            // 用户主页 → 正则提取昵称/头像/IP
            let html = try await api.fetchUserProfileHTML(secUid: secUid, cookie: cookie)
            var info = UserInfoDisplay()
            info.nickname = DouyinLinkParser.match(Douyin.nicknameRegex, in: html)
            info.avatarUrl = DouyinLinkParser.match(Douyin.avatarRegex, in: html)
            info.ip = DouyinLinkParser.match(Douyin.ipRegex, in: html)
            userInfo = info

            // 逐个主播查询粉丝团信息
            var list: [FansClubItemDisplay] = []
            for s in streamers {
                let resp = try await api.fetchFansClubInfo(cookie: cookie,
                                                           targetSecUid: secUid,
                                                           anchorSecUid: s.secUid)
                var item = FansClubItemDisplay()
                item.nickname = resp.data?.anchor?.nickname ?? s.nickname
                item.avatarUrl = resp.data?.anchor?.avatarThumb ?? s.avatarUrl
                if let f = resp.data?.fansclub {
                    item.level = f.level.map { String($0) } ?? ""
                    item.state = f.status ?? 0
                }
                list.append(item)
            }
            items = list

            // 存入历史
            context.insert(HistoryForFansClub(url: input, nickname: info.nickname))
            try? context.save()

        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "查询失败：\(error.localizedDescription)"
        }
    }
}
