import Foundation
import SwiftData

// MARK: - 本地数据库实体（对应原 Android Room 表）

/// 粉丝团页面的主播列表（原 StreamerForFansClub）
@Model
final class StreamerForFansClub {
    var avatarUrl: String
    var displayOrder: Int
    var nickname: String
    var secUid: String

    init(avatarUrl: String, displayOrder: Int, nickname: String, secUid: String) {
        self.avatarUrl = avatarUrl
        self.displayOrder = displayOrder
        self.nickname = nickname
        self.secUid = secUid
    }
}

/// 直播人气页面的主播列表（原 StreamerForLive，多 uid / webRids）
@Model
final class StreamerForLive {
    var avatarUrl: String
    var displayOrder: Int
    var nickname: String
    var secUid: String
    var uid: String
    var webRids: String

    init(avatarUrl: String, displayOrder: Int, nickname: String, secUid: String, uid: String, webRids: String) {
        self.avatarUrl = avatarUrl
        self.displayOrder = displayOrder
        self.nickname = nickname
        self.secUid = secUid
        self.uid = uid
        self.webRids = webRids
    }
}

/// 粉丝团查询历史（原 HistoryForFansClub）
@Model
final class HistoryForFansClub {
    @Attribute(.unique) var url: String
    var nickname: String

    init(url: String, nickname: String) {
        self.url = url
        self.nickname = nickname
    }
}
