import Flutter
import SwiftUI
import UIKit

final class CcComicsListFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?) -> FlutterPlatformView {
    ComicShelfPlatformView(frame: frame, model: ComicShelfModel(id: id, args: args, messenger: messenger))
  }
}

private final class ComicShelfPlatformView: NSObject, FlutterPlatformView {
  let container: ComicShelfContainer

  init(frame: CGRect, model: ComicShelfModel) {
    container = ComicShelfContainer(frame: frame, model: model)
  }

  func view() -> UIView { container }
}

private final class ComicShelfContainer: UIView {
  private let host: UIHostingController<ComicShelfPage>

  init(frame: CGRect, model: ComicShelfModel) {
    host = UIHostingController(rootView: ComicShelfPage(model: model))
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
    var ancestor: UIResponder? = next
    while let current = ancestor, !(current is UIViewController) { ancestor = current.next }
    guard let parent = ancestor as? UIViewController else { return }
    parent.addChild(host)
    host.view.frame = bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(host.view)
    host.didMove(toParent: parent)
  }
}

private struct ShelfBook: Identifiable {
  let id: String
  let title: String
  let author: String
  let metadata: String
  let image: String
  let finished: Bool

  init?(data: [String: Any]) {
    guard let uid = data["id"] as? String, !uid.isEmpty else { return nil }
    id = uid
    title = data["title"] as? String ?? ""
    author = data["author"] as? String ?? ""
    metadata = data["metadata"] as? String ?? ""
    image = data["image"] as? String ?? ""
    finished = data["finished"] as? Bool == true
  }

  var spoken: String {
    [title, author, metadata].filter { !$0.isEmpty }.joined(separator: "，")
  }
}

private struct ShelfSort: Identifiable {
  let id: String
  let name: String

  init?(data: [String: String]) {
    guard let id = data["id"], let name = data["name"] else { return nil }
    self.id = id
    self.name = name
  }
}

private struct ShelfState {
  let title: String
  let rows: [ShelfBook]
  let sorts: [ShelfSort]
  let sort: String
  let page: Int
  let pages: Int
  let total: Int?
  let loading: Bool
  let error: Bool
  let failedPage: Int?
  let replacing: Bool
  let failedJump: Bool
  let canPrefetch: Bool
  let scrollRevision: Int
  let token: Int
  let grid: Bool
  let dark: Bool
  let scale: CGFloat
  let tint: Color

  init(_ args: Any?) {
    let data = args as? [String: Any] ?? [:]
    title = data["title"] as? String ?? "漫画"
    rows = (data["rows"] as? [[String: Any]] ?? []).compactMap(ShelfBook.init)
    sorts = (data["sorts"] as? [[String: String]] ?? []).compactMap(ShelfSort.init)
    sort = data["sort"] as? String ?? "dd"
    page = max(0, data["page"] as? Int ?? 0)
    pages = max(0, data["pages"] as? Int ?? 0)
    total = data["total"] as? Int
    failedPage = data["failedPage"] as? Int
    loading = data["loading"] as? Bool == true
    error = data["error"] as? Bool == true
    replacing = data["replacing"] as? Bool == true
    failedJump = data["failedJump"] as? Bool == true
    canPrefetch = data["canPrefetch"] as? Bool == true
    scrollRevision = data["scrollRevision"] as? Int ?? 0
    token = data["token"] as? Int ?? 0
    grid = data["grid"] as? Bool == true
    dark = data["dark"] as? Bool == true
    scale = min(2, max(0.6, CGFloat((data["scale"] as? NSNumber)?.doubleValue ?? 1)))
    let tint = (data["tint"] as? NSNumber)?.uint32Value ?? 0x007AFF
    self.tint = Color(red: Double((tint >> 16) & 255) / 255,
                      green: Double((tint >> 8) & 255) / 255,
                      blue: Double(tint & 255) / 255)
  }

  var ticket: [String: Int] { ["page": page, "token": token] }
}

private final class ComicShelfModel: ObservableObject {
  @Published var state: ShelfState
  private let channel: FlutterMethodChannel

  init(id: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    state = ShelfState(args)
    channel = FlutterMethodChannel(name: "cc_comic/comics_list/\(id)", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { return result(FlutterMethodNotImplemented) }
      self?.state = ShelfState(call.arguments)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func send(_ method: String, _ argument: Any? = nil) {
    channel.invokeMethod(method, arguments: argument)
  }

  @MainActor
  func cover(_ id: String) async -> String? {
    await withCheckedContinuation { continuation in
      channel.invokeMethod("cover", arguments: id) { result in
        continuation.resume(returning: result as? String)
      }
    }
  }
}

private struct ComicShelfPage: View {
  @ObservedObject var model: ComicShelfModel
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var pickingPage = false
  @State private var visibleBook: String?
  @State private var userScrolled = false
  private var state: ShelfState { model.state }
  private var grid: Bool { state.grid && !typeSize.isAccessibilitySize }

  var body: some View {
    NavigationStack {
      listContent
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
        .navigationTitle(state.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .topBarLeading) {
            Button("返回", systemImage: "chevron.backward") { model.send("back") }
              .labelStyle(.iconOnly)
          }
          ToolbarItem(placement: .topBarTrailing) { optionsMenu }
        }
        .sheet(isPresented: $pickingPage) {
          ShelfPageChooser(current: state.page, pages: state.pages) { value in
            model.send("page", value)
          }
          .presentationDetents([.medium, .large])
        }
    }
    .tint(state.tint)
    .environment(\.colorScheme, state.dark ? .dark : .light)
    .onChange(of: state.scrollRevision) { _, _ in
      visibleBook = nil
      userScrolled = false
    }
  }

  private var optionsMenu: some View {
    Menu {
      Picker("排序", selection: Binding(get: { state.sort }, set: { model.send("sort", $0) })) {
        ForEach(state.sorts) { value in Text(value.name).tag(value.id) }
      }
      Picker("显示方式", selection: Binding(get: { state.grid ? "grid" : "list" }, set: { model.send("display", $0) })) {
        Label("封面网格", systemImage: "square.grid.2x2").tag("grid")
        Label("详细列表", systemImage: "list.bullet").tag("list")
      }
      if state.pages > 1 {
        Section {
          Button("跳转到页码", systemImage: "arrow.turn.down.right") { pickingPage = true }
        } header: {
          if state.page > 0 { Text("已载入至第 \(state.page) 页，共 \(state.pages) 页") }
        }
      }
    } label: {
      Label("浏览选项", systemImage: "ellipsis")
        .labelStyle(.iconOnly)
    }
    .accessibilityIdentifier("comicShelf.options")
  }

  @ViewBuilder private var listContent: some View {
    if state.loading && state.rows.isEmpty {
      ProgressView("正在加载漫画")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    } else if state.error {
      ContentUnavailableView {
        Label("加载失败", systemImage: "wifi.exclamationmark")
      } description: {
        Text("请检查网络连接后重试。")
      } actions: {
        Button("重试") { model.send("retry") }
          .buttonStyle(.bordered)
          .controlSize(.large)
      }
    } else if state.rows.isEmpty {
      ContentUnavailableView {
        Label("暂无漫画", systemImage: "books.vertical")
      } description: {
        Text(state.pages > 1 ? "这页没有可显示的漫画。" : "这里还没有可显示的漫画。")
      } actions: {
        listFooter(allowsPrefetch: false)
      }
    } else {
      ScrollView {
        VStack(alignment: .leading, spacing: 4) {
          if state.loading && state.replacing {
            ProgressView("正在切换页面")
              .font(.footnote)
              .frame(maxWidth: .infinity, minHeight: 44)
          } else if state.failedJump, let failed = state.failedPage {
            retryPage(failed)
          }
          if let total = state.total {
            Text("共 \(total.formatted()) 部漫画")
              .font(.footnote)
              .foregroundStyle(.secondary)
              .padding(.top, 8)
              .padding(.bottom, 4)
              .accessibilityIdentifier("comicShelf.total")
          }
          if grid {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: max(96, 106 * state.scale)), spacing: 12, alignment: .top)], spacing: 18) {
              ForEach(state.rows) { book in gridTile(book).id(book.id) }
            }
            .scrollTargetLayout()
          } else {
            LazyVStack(spacing: 0) {
              ForEach(state.rows) { book in
                VStack(spacing: 0) {
                  row(book)
                  if book.id != state.rows.last?.id { Divider().padding(.leading, 68) }
                }
                .id(book.id)
              }
            }
            .scrollTargetLayout()
          }
          if !state.failedJump { listFooter(allowsPrefetch: true) }
        }
        .frame(maxWidth: 730)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
      }
      .scrollPosition(id: $visibleBook, anchor: .top)
      .onScrollPhaseChange { _, phase in
        if phase == .interacting { userScrolled = true }
      }
      .id(state.scrollRevision)
    }
  }

  @ViewBuilder private func listFooter(allowsPrefetch: Bool) -> some View {
    if let failed = state.failedPage, !state.loading {
      retryPage(failed)
    } else if state.loading {
      if !state.replacing {
        ProgressView("正在加载更多")
          .font(.footnote)
          .frame(maxWidth: .infinity, minHeight: 44)
      }
    } else if state.page > 0 && state.page < state.pages {
      Button {
        model.send("loadMore", state.ticket)
      } label: {
        Text("加载更多")
          .font(.subheadline)
          .frame(maxWidth: .infinity, minHeight: 44)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .foregroundStyle(state.tint)
      .onScrollVisibilityChange(threshold: 0.15) { visible in
        if allowsPrefetch && visible && userScrolled && state.canPrefetch {
          model.send("prefetch", state.ticket)
        }
      }
    } else if state.pages > 1 {
      Text("已到底部")
        .font(.footnote).foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: 44)
    }
  }

  private func retryPage(_ page: Int) -> some View {
    Button {
      model.send("retry")
    } label: {
      Label("第 \(page) 页加载失败，重试", systemImage: "arrow.clockwise")
        .multilineTextAlignment(.center)
        .font(.footnote)
        .foregroundStyle(state.tint)
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }

  private func artwork(_ book: ShelfBook) -> some View {
    CcCachedArtwork(key: book.image, symbol: "book.closed") { await model.cover(book.id) }
      .clipShape(.rect(cornerRadius: 8))
  }

  private func row(_ book: ShelfBook) -> some View {
    Button { model.send("open", book.id) } label: {
      HStack(spacing: 12) {
        artwork(book)
          .frame(width: 56, height: 78)
        VStack(alignment: .leading, spacing: 4) {
          Text(book.title)
            .font(.headline)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
          if !book.author.isEmpty {
            Text(book.author)
              .font(.subheadline)
              .foregroundStyle(.secondary)
              .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
          }
          if !book.metadata.isEmpty {
            Text(book.metadata)
              .font(.footnote)
              .foregroundStyle(.secondary)
              .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Image(systemName: "chevron.forward")
          .font(.footnote.weight(.semibold))
          .foregroundStyle(.tertiary)
          .accessibilityHidden(true)
      }
      .padding(.vertical, 8)
      .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(book.spoken)
    .accessibilityIdentifier("comicShelf.book.\(book.id)")
  }

  private func gridTile(_ book: ShelfBook) -> some View {
    Button { model.send("open", book.id) } label: {
      VStack(alignment: .leading, spacing: 6) {
        artwork(book).aspectRatio(1 / 1.4, contentMode: .fit)
          .overlay(alignment: .bottomLeading) {
            if book.finished {
              Text("完结")
                .font(.caption2.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.black.opacity(0.75), in: .capsule)
                .padding(6)
            }
          }
        Text(book.title).font(.subheadline.weight(.medium))
          .multilineTextAlignment(.leading)
          .lineLimit(2, reservesSpace: true)
      }
      .frame(maxWidth: .infinity, alignment: .topLeading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(book.spoken)
  }
}

private struct ShelfPageChooser: View {
  let current: Int
  let pages: Int
  let select: (Int) -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var draft = ""
  @FocusState private var focused: Bool

  private var target: Int? {
    let clean = draft.trimmingCharacters(in: .whitespacesAndNewlines)
    guard clean.utf8.allSatisfy({ 48...57 ~= $0 }), let parsed = Int(clean),
          (1...max(1, pages)).contains(parsed) else { return nil }
    return parsed
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("输入页码", text: $draft)
            .keyboardType(.numberPad)
            .focused($focused)
            .onSubmit(jump)
            .accessibilityIdentifier("comicShelf.jumpField")
        } header: {
          Text("输入 1 至 \(pages) 之间的页码")
        } footer: {
          Text("当前第 \(current) 页")
        }
      }
      .navigationTitle("跳转到页码")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("跳转", action: jump).disabled(target == nil)
        }
      }
      .defaultFocus($focused, true)
    }
  }

  private func jump() {
    guard let target else { return }
    dismiss()
    select(target)
  }
}
