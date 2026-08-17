import SwiftUI
import SwiftData

struct LiveView: View {
    @Environment(\.modelContext) private var context
    @Query private var streamers: [StreamerForLive]
    @State private var vm = LiveViewModel()
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // 控制区
                HStack {
                    Button {
                        Task { await vm.load(streamers: streamers) }
                    } label: {
                        Label("刷新", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .disabled(vm.isLoading)

                    Toggle("自动刷新", isOn: Binding(
                        get: { vm.autoRefreshEnabled },
                        set: { vm.autoRefreshEnabled = $0; vm.startAutoRefresh() }
                    ))
                    .fixedSize()

                    Stepper("\(vm.autoRefreshInterval)s", value: $vm.autoRefreshInterval, in: 1...60)
                        .fixedSize()
                }
                .padding(.horizontal)

                if vm.isLoading {
                    ProgressView("查询中…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let err = vm.errorMessage {
                    Text(err).foregroundStyle(.red).padding()
                } else {
                    List(vm.items) { item in
                        rankRow(item)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("直播人气")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Label("添加主播", systemImage: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) {
                AddStreamerSheet(mode: .live)
            }
        }
    }

    private func rankRow(_ item: LiveRankItemDisplay) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.streamer.nickname).font(.headline)
                Spacer()
                Text(item.title).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Text("在线 \(item.userCount)")
                if item.userCountDiff != 0 {
                    Text(diffText(item.userCountDiff))
                        .foregroundStyle(item.userCountDiff > 0 ? .red : .green)
                }
                Spacer()
                Text("访问 \(item.visits)")
                if item.visitsDiff != 0 {
                    Text(diffText(item.visitsDiff))
                        .foregroundStyle(item.visitsDiff > 0 ? .red : .green)
                }
            }
            .font(.subheadline)
            if !item.message.isEmpty {
                Text(item.message).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func diffText(_ d: Int) -> String {
        d > 0 ? "▲\(d)" : "▼\(-d)"
    }
}
