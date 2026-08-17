import SwiftUI
import SwiftData

enum StreamerMode {
    case fansClub
    case live
}

struct AddStreamerSheet: View {
    let mode: StreamerMode

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var input = ""
    @State private var isLoading = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("主播链接") {
                    TextField("粘贴主播主页链接或 sec_uid", text: $input)
                        .autocorrectionDisabled()
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
                Section {
                    Button("添加") {
                        Task { await add() }
                    }
                    .disabled(isLoading || input.isEmpty)
                }
            }
            .navigationTitle("添加主播")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .overlay {
                if isLoading { ProgressView("添加中…") }
            }
        }
    }

    private func add() async {
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            let secUid = try await DouyinLinkParser.extractSecUid(input)

            let ok = await CookieManager.shared.ensureCookie()
            guard ok, let cookie = CookieManager.shared.cookieHeader else {
                error = "获取 Cookie 失败"
                return
            }

            // 抓主页拿昵称/头像
            let html = try await APIClient.shared.fetchUserProfileHTML(secUid: secUid, cookie: cookie)
            let nickname = DouyinLinkParser.match(Douyin.nicknameRegex, in: html)
            let avatar = DouyinLinkParser.match(Douyin.avatarRegex, in: html)

            switch mode {
            case .fansClub:
                let s = StreamerForFansClub(avatarUrl: avatar, displayOrder: 0,
                                            nickname: nickname, secUid: secUid)
                context.insert(s)
            case .live:
                // TODO: 联调核对 anchor_ids 取值（原 Android 用主播的 uid 字段）
                let resp = try await APIClient.shared.fetchWebRids(anchorIds: secUid)
                let webRid = resp.data?.anchorWebRids?[secUid] ?? ""
                let s = StreamerForLive(avatarUrl: avatar, displayOrder: 0,
                                        nickname: nickname, secUid: secUid,
                                        uid: secUid, webRids: webRid)
                context.insert(s)
            }
            try context.save()
            dismiss()
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
