import Foundation
import SwiftData
import Observation

// MARK: - 直播人气展示项（对应 LiveRankItem）

struct LiveRankItemDisplay: Identifiable {
    var id: String { streamer.secUid }
    let streamer: StreamerForLive
    var title: String = ""
    var message: String = ""
    var prompts: String = ""
    var userCount: Int = 0
    var userCountDiff: Int = 0
    var visits: Int = 0
    var visitsDiff: Int = 0
}

// MARK: - 直播人气 ViewModel（对应 LivePeopleViewModel）

@Observable
@MainActor
final class LiveViewModel {
    var isLoading = false
    var errorMessage: String?
    var items: [LiveRankItemDisplay] = []

    var autoRefreshEnabled = false
    var autoRefreshInterval = 1  // 秒

    private let api = APIClient.shared
    private var previous: [String: (userCount: Int, visits: Int)] = [:]
    private var refreshTask: Task<Void, Never>?

    func startAutoRefresh() {
        refreshTask?.cancel()
        guard autoRefreshEnabled else { return }
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64((self?.autoRefreshInterval ?? 1) * 1_000_000_000))
                await self?.load(streamers: self?.streamers ?? [])
            }
        }
    }

    private var streamers: [StreamerForLive] = []

    func load(streamers: [StreamerForLive]) async {
        self.streamers = streamers
        guard !streamers.isEmpty else { items = []; return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let ok = await CookieManager.shared.ensureCookie()
            guard ok, let cookie = CookieManager.shared.cookieHeader else {
                errorMessage = "获取 Cookie 失败"
                return
            }

            var list: [LiveRankItemDisplay] = []
            for s in streamers {
                // 房间信息（带 a_bogus）→ enterRoomId
                let roomResp = try await api.fetchLiveRoomId(cookie: cookie, webRid: s.webRids)
                let enterRoomId = roomResp.data?.data?.first?.enterRoomId ?? ""

                var item = LiveRankItemDisplay(streamer: s)
                item.title = roomResp.data?.data?.first?.title ?? ""
                item.prompts = roomResp.data?.prompts ?? ""

                if !enterRoomId.isEmpty {
                    let live = try await api.fetchLiveInfo(roomId: enterRoomId)
                    item.userCount = live.data?.room?.userCount ?? 0
                    item.visits = live.data?.room?.visits ?? 0
                    item.title = live.data?.room?.title ?? item.title
                }

                // 计算相对上一次的差值
                if let prev = previous[s.secUid] {
                    item.userCountDiff = item.userCount - prev.userCount
                    item.visitsDiff = item.visits - prev.visits
                }
                previous[s.secUid] = (item.userCount, item.visits)
                list.append(item)
            }
            items = list
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "查询失败：\(error.localizedDescription)"
        }
    }
}
