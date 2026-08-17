import Foundation

// MARK: - 抖音接口响应模型（Codable）
//
// 说明：以下结构依据反编译产物的 @SerializedName 注解重建。
// 抖音接口返回体非常庞大，这里只声明 UI 实际用到的字段。
// JSON key 已集中写在各 CodingKeys 枚举中，若真机联调时字段取不到，
// 只需对照抓包响应微调这里的 key 即可（改动集中在几个枚举内）。

// MARK: 通用用户对象
struct DouyinUser: Codable {
    let nickname: String?
    let avatarThumb: String?
    let avatarMedium: String?
    let secUid: String?
    let displayId: String?
    let city: String?
    let signature: String?
    let ipLocation: String?
    let webRid: String?

    enum CodingKeys: String, CodingKey {
        case nickname, city, signature
        case avatarThumb = "avatar_thumb"
        case avatarMedium = "avatar_medium"
        case secUid = "sec_uid"
        case displayId = "display_id"
        case ipLocation = "ip_location"
        case webRid = "web_rid"
    }
}

// MARK: 粉丝团信息 /webcast/user/profile/
struct FansClubResponse: Codable {
    let statusCode: Int?
    let data: FansClubData?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case data
    }
}

struct FansClubData: Codable {
    let user: DouyinUser?        // 目标用户
    let anchor: DouyinUser?      // 主播（anchor）
    let fansclub: FansClubRelation?

    enum CodingKeys: String, CodingKey {
        case user, anchor, fansclub
    }
}

struct FansClubRelation: Codable {
    let level: Int?
    let clubName: String?
    let status: Int?
    let title: String?
    let isMystery: Bool?

    enum CodingKeys: String, CodingKey {
        case level, status, title
        case clubName = "club_name"
        case isMystery = "is_mystery"
    }
}

// MARK: 直播信息 /webcast/room/reflow/info/
struct LiveInfoResponse: Codable {
    let statusCode: Int?
    let data: LiveInfoData?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case data
    }
}

struct LiveInfoData: Codable {
    let room: LiveRoom?
    let user: DouyinUser?
}

struct LiveRoom: Codable {
    let title: String?
    let userCount: Int?
    let userCountStr: String?
    let visits: Int?

    enum CodingKeys: String, CodingKey {
        case title, visits
        case userCount = "user_count"
        case userCountStr = "user_count_str"
    }
}

// MARK: 房间信息 /webcast/room/web/enter/
struct LiveRoomIdResponse: Codable {
    let statusCode: Int?
    let data: RoomEnterData?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case data
    }
}

struct RoomEnterData: Codable {
    let data: [RoomEnterItem]?
    let user: DouyinUser?
    let prompts: String?

    enum CodingKeys: String, CodingKey {
        case data, user, prompts
    }
}

struct RoomEnterItem: Codable {
    let enterRoomId: String?
    let title: String?
    let roomStatus: Int?

    enum CodingKeys: String, CodingKey {
        case title
        case enterRoomId = "enter_room_id"
        case roomStatus = "room_status"
    }
}

// MARK: 批量 web_rid /webcast/web/get_web_rids/
struct WebRidsResponse: Codable {
    let statusCode: Int?
    let data: WebRidsData?

    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case data
    }
}

struct WebRidsData: Codable {
    let anchorWebRids: [String: String]?

    enum CodingKeys: String, CodingKey {
        case anchorWebRids = "anchor_web_rids"
    }
}
