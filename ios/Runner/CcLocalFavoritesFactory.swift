import Flutter
import SwiftUI
import UIKit

final class CcLocalFavoritesFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?) -> FlutterPlatformView {
    let channel = FlutterMethodChannel(name: "cc_comic/local_favorites/\(id)", binaryMessenger: messenger)
    return FavoritesPlatformView(frame: frame, channel: channel, arguments: args)
  }
}

private final class FavoritesPlatformView: NSObject, FlutterPlatformView {
  private let container: FavoritesContainer
  init(frame: CGRect, channel: FlutterMethodChannel, arguments: Any?) {
    container = FavoritesContainer(frame: frame, model: FavoritesModel(channel, arguments))
    super.init()
  }
  func view() -> UIView { container }
}

private final class FavoritesContainer: UIView {
  let host: UIHostingController<FavoritesPage>
  init(frame: CGRect, model: FavoritesModel) {
    host = UIHostingController(rootView: FavoritesPage(model: model))
    super.init(frame: frame)
    host.view.backgroundColor = .systemBackground
  }
  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError() }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    guard window != nil else {
      if host.parent != nil {
        host.willMove(toParent: nil)
        host.view.removeFromSuperview()
        host.removeFromParent()
      }
      return
    }
    guard host.parent == nil else { return }
    var responder: UIResponder? = next
    while let current = responder, !(current is UIViewController) { responder = current.next }
    guard let parent = responder as? UIViewController else { return }
    parent.addChild(host)
    host.view.frame = bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(host.view)
    host.didMove(toParent: parent)
  }
}

private struct FavoriteFolder: Identifiable, Equatable {
  let id: Int
  let name: String
  let count: Int
  init?(_ data: [String: Any]) {
    guard let id = data["id"] as? Int, let name = data["name"] as? String else { return nil }
    self.id = id
    self.name = name
    count = data["count"] as? Int ?? 0
  }
}

private struct FavoriteBook: Identifiable {
  let id: String
  let title: String
  let author: String
  let detail: String
  let cacheKey: String
  let tags: [String]
  init?(_ data: [String: Any]) {
    guard let id = data["id"] as? String, let title = data["title"] as? String else { return nil }
    self.id = id
    self.title = title
    author = data["author"] as? String ?? ""
    detail = data["detail"] as? String ?? ""
    cacheKey = data["key"] as? String ?? id
    tags = data["tags"] as? [String] ?? []
  }
  func matches(_ text: String) -> Bool {
    title.localizedCaseInsensitiveContains(text) ||
      author.localizedCaseInsensitiveContains(text) ||
      tags.contains { $0.localizedCaseInsensitiveContains(text) }
  }
}

private final class FavoritesModel: ObservableObject {
  @Published var folders = [FavoriteFolder]()
  @Published var books = [FavoriteBook]()
  @Published var selected: Int?
  @Published var isLoading = true
  @Published var isBusy = false
  @Published var failure: String?
  @Published var errorMessage: String?
  @Published var dark = false
  @Published var tint = Color.accentColor
  var total = 0
  var grid = false
  var scale: CGFloat = 1
  private let channel: FlutterMethodChannel

  init(_ channel: FlutterMethodChannel, _ args: Any?) {
    self.channel = channel
    updateAppearance(args)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "ready": self.run("load")
      case "appearance": self.updateAppearance(call.arguments)
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
  }
  deinit { channel.setMethodCallHandler(nil) }

  private func updateAppearance(_ args: Any?) {
    guard let info = args as? [String: Any] else { return }
    dark = info["dark"] as? Bool ?? false
    if let color = (info["tint"] as? NSNumber)?.uint32Value {
      tint = Color(red: Double(color >> 16 & 255)/255, green: Double(color >> 8 & 255)/255,
                   blue: Double(color & 255)/255)
    }
  }

  func back() { channel.invokeMethod("back", arguments: nil) }

  @MainActor
  func loadPath(_ id: String) async -> String? {
    await withCheckedContinuation { continuation in
      channel.invokeMethod("artwork", arguments: id) { continuation.resume(returning: $0 as? String) }
    }
  }

  func run(_ command: String, _ args: [String: Any] = [:]) {
    guard !isBusy else { return }
    isBusy = true
    channel.invokeMethod(command, arguments: args) { [weak self] response in
      guard let self else { return }
      defer {
        self.isLoading = false
        self.isBusy = false
      }
      guard let data = response as? [String: Any] else {
        let text = (response as? FlutterError)?.message ?? "操作未完成，请重试。"
        if self.isLoading || self.failure != nil { self.failure = text }
        else { self.errorMessage = text }
        return
      }
      self.failure = nil
      self.total = data["total"] as? Int ?? 0
      self.selected = data["selected"] as? Int
      self.grid = data["grid"] as? Bool ?? false
      self.scale = max(0.5, min(2, (data["scale"] as? NSNumber)?.doubleValue ?? 1))
      self.folders = (data["folders"] as? [[String: Any]] ?? []).compactMap(FavoriteFolder.init)
      self.books = (data["comics"] as? [[String: Any]] ?? []).compactMap(FavoriteBook.init)
    }
  }
}

private struct FavoritesPage: View {
  @ObservedObject var model: FavoritesModel
  @State private var search = ""
  @State private var creating = false
  @State private var name = ""
  @State private var removing: FavoriteBook?
  @State private var managing = false
  @Environment(\.dynamicTypeSize) private var typeSize

  private var folder: FavoriteFolder? { model.folders.first { $0.id == model.selected } }

  var body: some View {
    NavigationStack {
      Group {
        if model.isLoading {
          ProgressView("正在加载收藏夹")
        } else if let failure = model.failure {
          ContentUnavailableView {
            Label("无法打开收藏夹", systemImage: "exclamationmark.triangle")
          } description: {
            Text(failure)
          } actions: {
            Button("重试") { model.run("load") }.disabled(model.isBusy)
          }
        } else if model.books.isEmpty {
          empty
        } else {
          collection
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "搜索标题、作者或标签")
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .navigationTitle(folder?.name ?? "本地收藏夹")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("返回", systemImage: "chevron.backward") { model.back() }
            .labelStyle(.iconOnly)
        }
        ToolbarItem(placement: .topBarTrailing) {
          folderMenu.disabled(model.isLoading || model.failure != nil || model.isBusy)
        }
      }
      .sheet(isPresented: $managing) {
        FolderManager(model: model)
      }
      .alert("新建收藏夹", isPresented: $creating) {
        TextField("收藏夹名称", text: $name)
        Button("取消", role: .cancel) {}
        Button("新建") { model.run("create", ["name": name]) }
          .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
      .alert("从此收藏夹移除？", isPresented: Binding(
        get: { removing != nil }, set: { if !$0 { removing = nil } }
      ), presenting: removing) { book in
        Button("移除", role: .destructive) {
          if let folder { model.run("remove", ["folder": folder.id, "comic": book.id]) }
        }
        Button("取消", role: .cancel) {}
      } message: { book in
        Text("将《\(book.title)》从当前收藏夹移除，其他收藏夹不受影响。")
      }
      .alert("无法完成操作", isPresented: Binding(
        get: { !managing && model.errorMessage != nil },
        set: { if !$0 { model.errorMessage = nil } }
      )) { Button("好", role: .cancel) {} } message: { Text(model.errorMessage ?? "") }
      .onChange(of: model.selected) { _, _ in search = "" }
    }
    .tint(model.tint)
    .environment(\.colorScheme, model.dark ? .dark : .light)
  }

  private func newFolder() {
    name = ""
    creating = true
  }

  private var folderMenu: some View {
    Menu {
      if !model.folders.isEmpty {
        Section("切换收藏夹") {
          Button {
            model.run("select")
          } label: { Label("全部收藏（\(model.total)）", systemImage: folder == nil ? "checkmark" : "books.vertical") }
          ForEach(model.folders) { item in
            Button {
              model.run("select", ["folder": item.id])
            } label: {
              Label("\(item.name)（\(item.count)）", systemImage: item.id == model.selected ? "checkmark" : "folder")
            }
          }
        }
      }
      Button("新建收藏夹", systemImage: "folder.badge.plus", action: newFolder)
      if !model.folders.isEmpty {
        Button("管理收藏夹", systemImage: "folder.badge.gearshape") { managing = true }
      }
    } label: {
      Label("切换或管理收藏夹", systemImage: "folder")
    }
    .accessibilityIdentifier("favorites.folders")
  }

  private var empty: some View {
    ContentUnavailableView {
      Label(folder == nil ? "暂无本地收藏" : "这个收藏夹还是空的",
            systemImage: folder == nil ? "books.vertical" : "folder")
    } description: {
      Text(typeSize.isAccessibilitySize
        ? "在漫画详情页，\n点「更多操作」，\n选择「放入收藏夹」。"
        : "在漫画详情页点开「更多操作」，\n选择「放入收藏夹」。")
    } actions: {
      if model.folders.isEmpty {
        Button(action: newFolder) {
          Label("新建收藏夹", systemImage: "folder.badge.plus")
            .frame(minHeight: 24)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
      } else if folder != nil {
        Button("查看全部收藏") { model.run("select") }
      } else {
        Button("管理收藏夹") { managing = true }
      }
    }
    .disabled(model.isBusy)
  }

  @ViewBuilder private var collection: some View {
    let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
    let rows = term.isEmpty ? model.books : model.books.filter { $0.matches(term) }
    if rows.isEmpty {
      ContentUnavailableView.search(text: term)
    } else if model.grid && !typeSize.isAccessibilitySize {
      ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: max(98, 112 * model.scale)), spacing: 12)],
                  alignment: .leading, spacing: 18) {
          ForEach(rows) { book in
            Button {
              open(book)
            } label: {
              VStack(alignment: .leading, spacing: 6) {
                artwork(book).aspectRatio(1 / 1.4, contentMode: .fit)
                Text(book.title).font(.subheadline.weight(.medium)).lineLimit(2, reservesSpace: true)
              }
              .frame(maxWidth: .infinity, alignment: .topLeading)
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .contextMenu { bookActions(book) }
          }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
      }
      .scrollDismissesKeyboard(.immediately)
    } else {
      List(rows) { book in
        Button {
          open(book)
        } label: {
          HStack(spacing: 12) {
            artwork(book).frame(width: 64, height: 90)
            VStack(alignment: .leading, spacing: 5) {
              Text(book.title).font(.headline).lineLimit(typeSize.isAccessibilitySize ? nil : 2)
              if !book.author.isEmpty { Text(book.author).font(.subheadline).foregroundStyle(.secondary) }
              Text(book.detail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").font(.footnote.weight(.medium))
              .foregroundStyle(.tertiary).accessibilityHidden(true)
          }
          .padding(.vertical, 3).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu { bookActions(book) }
        .swipeActions(allowsFullSwipe: false) {
          if folder != nil {
            Button("移除", systemImage: "minus.circle") { removing = book }.tint(.red)
          }
        }
      }
      .listStyle(.plain)
      .scrollDismissesKeyboard(.immediately)
    }
  }

  private func open(_ book: FavoriteBook) {
    model.run("open", ["comic": book.id])
  }

  private func artwork(_ book: FavoriteBook) -> some View {
    CcCachedArtwork(key: book.cacheKey, symbol: "book.closed",
                    loadPath: { await model.loadPath(book.id) })
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
      .accessibilityHidden(true)
  }

  @ViewBuilder private func bookActions(_ book: FavoriteBook) -> some View {
    Button("复制标题", systemImage: "doc.on.doc") { UIPasteboard.general.string = book.title }
    if folder != nil {
      Button("移除漫画", systemImage: "minus.circle", role: .destructive) { removing = book }
    }
  }
}

private struct FolderManager: View {
  @ObservedObject var model: FavoritesModel
  @Environment(\.dismiss) private var dismiss
  @State private var renaming: FavoriteFolder?
  @State private var deleting: FavoriteFolder?
  @State private var name = ""
  @State private var draft: [FavoriteFolder]?
  var body: some View {
    NavigationStack {
      List {
        ForEach(draft ?? model.folders) { folder in
          HStack(spacing: 12) {
            Image(systemName: "folder").foregroundStyle(model.tint)
            Text(folder.name)
            Spacer(minLength: 4)
            Text("\(folder.count)").foregroundStyle(.secondary).font(.subheadline)
            if draft == nil {
              Menu {
                Button("重命名", systemImage: "pencil") {
                  name = folder.name
                  renaming = folder
                }
                Button("删除", systemImage: "trash", role: .destructive) { deleting = folder }
              } label: {
                Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44)
              }
              .accessibilityLabel("管理\(folder.name)")
            }
          }
        }
        .onMove { source, destination in
          draft?.move(fromOffsets: source, toOffset: destination)
        }
      }
      .environment(\.editMode, .constant(draft == nil ? .inactive : .active))
      .disabled(model.isBusy)
      .navigationTitle("管理收藏夹")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(draft == nil ? "完成" : "取消") {
            if draft != nil { draft = nil } else { dismiss() }
          }
        }
        if model.folders.count > 1 {
          ToolbarItem(placement: .primaryAction) {
            Button(draft == nil ? "排序" : "保存") {
              if let draft {
                model.run("sort", ["ids": draft.map(\.id)])
                self.draft = nil
              } else {
                draft = model.folders
              }
            }.disabled(model.isBusy)
          }
        }
      }
      .alert("重命名收藏夹", isPresented: Binding(
        get: { renaming != nil }, set: { if !$0 { renaming = nil } }
      ), presenting: renaming) { folder in
        TextField("收藏夹名称", text: $name)
        Button("取消", role: .cancel) {}
        Button("保存") { model.run("rename", ["folder": folder.id, "name": name]) }
          .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
      .alert("删除收藏夹？", isPresented: Binding(
        get: { deleting != nil }, set: { if !$0 { deleting = nil } }
      ), presenting: deleting) { folder in
        Button("删除", role: .destructive) { model.run("delete", ["folder":folder.id]) }
        Button("取消", role: .cancel) {}
      } message: { folder in
        Text("将删除「\(folder.name)」及其收藏记录，其他收藏夹不受影响。")
      }
      .alert("无法完成操作", isPresented: Binding(
        get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } }
      )) { Button("好", role: .cancel) {} } message: { Text(model.errorMessage ?? "") }
      .onChange(of: model.folders.isEmpty) { _, empty in if empty { dismiss() } }
    }
  }
}
