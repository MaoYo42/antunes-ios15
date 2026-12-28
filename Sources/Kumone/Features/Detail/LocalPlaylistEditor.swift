#if os(iOS)
import SwiftUI
import PhotosUI

struct LocalPlaylistEditor: View {
    let playlist: LocalPlaylist
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var summary: String
    @State private var jpeg: Data?
    @State private var inCreated: Bool
    @State private var showCoverPicker = false
    @State private var loadingCover = false
    @State private var message = ""
    @AppStorage("libraryShowsCreatedPlaylists") private var showsCreated = true

    init(playlist: LocalPlaylist) {
        self.playlist = playlist
        _name = State(initialValue: playlist.name)
        _summary = State(initialValue: playlist.description)
        _jpeg = State(initialValue: playlist.coverJPEG)
        _inCreated = State(initialValue: playlist.inCreated == true)
    }

    var body: some View {
        CompatNavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        Group {
                            if let jpeg, let image = UIImage(data: jpeg) {
                                Image(uiImage: image).resizable().scaledToFill()
                            } else {
                                CachedAsyncImage(url: playlist.automaticCoverURL, animated: false)
                            }
                        }
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        Button("更换封面") {
                            showCoverPicker = true
                        }.buttonStyle(.borderless)
                        if loadingCover { ProgressView() }
                        else if jpeg != nil {
                            Button("恢复默认") { jpeg = nil }.buttonStyle(.borderless)
                        }
                    }
                    TextField("歌单名称", text: $name)
                }
                Section("歌单简介") {
                    if #available(iOS 16.0, *) {
                        TextField("添加歌单简介", text: $summary, axis: .vertical).lineLimit(3...8)
                    } else {
                        TextField("添加歌单简介", text: $summary)
                    }
                }
                Section {
                    Toggle("移到创建的歌单", isOn: $inCreated)
                } footer: {
                    Text(inCreated && !showsCreated
                         ? "创建的歌单已隐藏。开启展示后生效，期间仍可从本地聚合访问。"
                         : "移入后可与其他歌单一起排序。关闭开关即可移回本地聚合。")
                }
                if !message.isEmpty { Text(message).foregroundStyle(.red) }
            }
            .navigationTitle("编辑聚合歌单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        do {
                            try LocalPlaylistStore.shared.updateDetails(id: playlist.id, name: name,
                                description: summary, jpeg: jpeg, inCreated: inCreated)
                            dismiss()
                        } catch { message = "保存失败，请检查歌单和存储空间。" }
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loadingCover)
                }
            }
            .sheet(isPresented: $showCoverPicker) {
                CompatPHPickerSheet(filter: .images, selectionLimit: 1) { datas in
                    showCoverPicker = false
                    guard let data = datas.first else { return }
                    loadingCover = true
                    Task {
                        defer { loadingCover = false }
                        do {
                            let image = try await Task.detached(priority: .userInitiated) {
                                try PlaylistDescriptionSheet.squareJPEG(data)
                            }.value
                            jpeg = image
                            message = ""
                        } catch {
                            message = "无法读取封面，请换一张照片。"
                        }
                    }
                }
            }
        }
    }
}
#endif
