import SwiftUI
import SwiftData

struct FansClubView: View {
    @Environment(\.modelContext) private var context
    @Query private var streamers: [StreamerForFansClub]
    @State private var vm = FansClubViewModel()
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                // 输入区
                HStack {
                    TextField("粘贴用户主页链接或 sec_uid", text: $vm.input)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                    Button("开始查询") {
                        Task { await vm.query(streamers: streamers, context: context) }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isLoading || vm.input.isEmpty)
                }

                if vm.isLoading {
                    ProgressView("查询中…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let err = vm.errorMessage {
                    Text(err)
                        .foregroundStyle(.red)
                        .padding()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if let info = vm.userInfo {
                                userInfoCard(info)
                            }
                            ForEach(vm.items) { item in
                                fansClubCard(item)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding()
            .navigationTitle("粉丝团信息")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Label("添加主播", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddStreamerSheet(mode: .fansClub)
            }
        }
    }

    @ViewBuilder
    private func userInfoCard(_ info: UserInfoDisplay) -> some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: info.avatarUrl)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color.gray.opacity(0.2)
            }
            .frame(width: 56, height: 56)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(info.nickname).font(.headline)
                Text(info.ip).font(.caption).foregroundStyle(.secondary)
                if info.mystery { Text("神秘人").font(.caption).foregroundStyle(.purple) }
            }
            Spacer()
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(.quaternary))
    }

    @ViewBuilder
    private func fansClubCard(_ item: FansClubItemDisplay) -> some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: item.avatarUrl)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color.gray.opacity(0.2)
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(item.nickname).font(.subheadline).bold()
                Text("等级 \(item.level)").font(.caption)
                if !item.star.isEmpty { Text("星级 \(item.star)").font(.caption) }
                if !item.vip.isEmpty { Text("VIP \(item.vip)").font(.caption) }
            }
            Spacer()
            Text(item.state == 0 ? "未加入" : "已加入")
                .font(.caption)
                .foregroundStyle(item.state == 0 ? Color.secondary : Color.green)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(.quaternary))
    }
}
