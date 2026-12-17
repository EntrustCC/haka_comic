import Flutter
import SwiftUI
import UIKit

final class CcDownloadsFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?) -> FlutterPlatformView {
    let channel = FlutterMethodChannel(name: "cc_comic/downloads/\(id)", binaryMessenger: messenger)
    return DownloadsPlatformView(frame: frame, model: DownloadsModel(channel, args))
  }
}

private final class DownloadsPlatformView: NSObject, FlutterPlatformView {
  private let container: DownloadsContainer
  init(frame: CGRect, model: DownloadsModel) {
    container = DownloadsContainer(frame: frame, model: model)
    super.init()
  }
  func view() -> UIView { container }
}

private final class DownloadsContainer: UIView {
  private let host: UIHostingController<DownloadsPage>
  init(frame: CGRect, model: DownloadsModel) {
    host = UIHostingController(rootView: DownloadsPage(model: model))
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
    var responder = next
    while let current = responder, !(current is UIViewController) { responder = current.next }
    guard let parent = responder as? UIViewController else { return }
    parent.addChild(host)
    host.view.frame = bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    addSubview(host.view)
    host.didMove(toParent: parent)
  }
}

private enum DownloadStatus: String {
  case queued, downloading, paused, completed, error
  var label: String {
    switch self {
    case .queued: "等待下载"
    case .downloading: "下载中"
    case .paused: "已暂停"
    case .completed: "可离线阅读"
    case .error: "下载失败"
    }
  }
  var icon: String {
    switch self {
    case .queued: "clock"
    case .downloading: "arrow.down.circle"
    case .paused: "pause.circle"
    case .completed: "checkmark.circle.fill"
    case .error: "exclamationmark.circle"
    }
  }
  var tint: Color {
    switch self {
    case .downloading: .accentColor
    case .completed: .green
    case .error: .red
    default: .secondary
    }
  }
}

private struct DownloadRow: Identifiable {
  let id: String
  let title: String
  let status: DownloadStatus
  let imported: Bool
  let readable: Bool
  let completed: Int
  let total: Int
  let cacheKey: String

  init?(_ data: [String: Any]) {
    guard let id = data["id"] as? String, !id.isEmpty,
          let title = data["title"] as? String,
          let value = data["status"] as? String, let status = DownloadStatus(rawValue: value) else { return nil }
    self.id = id
    self.title = title
    self.status = status
    imported = data["imported"] as? Bool ?? false
    readable = data["readable"] as? Bool ?? false
    completed = max(0, data["completed"] as? Int ?? 0)
    total = max(0, data["total"] as? Int ?? 0)
    cacheKey = [id, data["coverKey"] as? String ?? ""].joined(separator: ":")
  }

  var action: (name: String, icon: String, command: String)? {
    switch status {
    case .downloading: ("暂停下载", "pause.circle", "pause")
    case .paused: ("继续下载", "play.circle", "resume")
    case .error: ("重试下载", "arrow.clockwise.circle", "resume")
    default: nil
    }
  }
}

private struct DownloadsState {
  let rows: [DownloadRow]
  let sort: String
  let speed: String
  let loadStatus: String
  let dark: Bool
  let tint: Color

  init(_ data: Any?) {
    let value = data as? [String: Any] ?? [:]
    rows = (value["rows"] as? [[String: Any]] ?? []).compactMap(DownloadRow.init)
    sort = value["sort"] as? String ?? "oldestFirst"
    speed = value["speed"] as? String ?? ""
    loadStatus = value["loadStatus"] as? String ?? "loading"
    dark = value["dark"] as? Bool ?? false
    if let rgb = (value["tint"] as? NSNumber)?.uint32Value {
      tint = Color(red: Double(rgb >> 16 & 255) / 255, green: Double(rgb >> 8 & 255) / 255,
                   blue: Double(rgb & 255) / 255)
    } else {
      tint = .accentColor
    }
  }
}

private final class DownloadsModel: ObservableObject {
  @Published var state: DownloadsState
  @Published var busy = false
  @Published var error: String?
  private let channel: FlutterMethodChannel

  init(_ channel: FlutterMethodChannel, _ args: Any?) {
    self.channel = channel
    state = DownloadsState(args)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { return result(FlutterMethodNotImplemented) }
      self?.state = DownloadsState(call.arguments)
      result(nil)
    }
  }
  deinit { channel.setMethodCallHandler(nil) }

  @discardableResult
  func send(_ command: String, _ args: Any? = nil, blocking: Bool = false,
            finished: (() -> Void)? = nil) -> Bool {
    guard !busy else { return false }
    if blocking { busy = true }
    channel.invokeMethod(command, arguments: args) { [weak self] response in
      if blocking { self?.busy = false }
      if let failure = response as? FlutterError {
        self?.error = failure.message ?? "无法完成操作，请重试。"
      } else {
        finished?()
      }
    }
    return true
  }

  @MainActor
  func cover(_ id: String) async -> String? {
    await withCheckedContinuation { continuation in
      channel.invokeMethod("artwork", arguments: id) { continuation.resume(returning: $0 as? String) }
    }
  }
}

private struct DownloadsPage: View {
  @ObservedObject var model: DownloadsModel
  @State private var selecting = false
  @State private var selected = Set<String>()
  @State private var confirmDelete = false
  @Environment(\.dynamicTypeSize) private var typeSize

  private var allIDs: Set<String> { Set(model.state.rows.map(\.id)) }
  private var selection: Set<String> { selected.intersection(allIDs) }
  private var canExport: Bool {
    !selection.isEmpty && model.state.rows.allSatisfy { !selection.contains($0.id) || $0.status == .completed }
  }

  var body: some View {
    NavigationStack {
      Group {
        switch model.state.loadStatus {
        case "loading":
          ProgressView("正在读取下载")
        case "failed":
          ContentUnavailableView {
            Label("无法读取下载", systemImage: "exclamationmark.triangle")
          } description: {
            Text("下载列表暂时无法打开，请重试。")
          } actions: {
            Button("重试") { model.send("reload") }.buttonStyle(.bordered)
          }
        default:
          if model.state.rows.isEmpty { empty } else { list }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .navigationTitle(selecting ? (selection.isEmpty ? "选择下载" : "已选 \(selection.count) 项") : "我的下载")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button(selecting ? "取消选择" : "返回", systemImage: selecting ? "xmark" : "chevron.backward") {
            if selecting { cancelSelection() } else { model.send("back") }
          }
          .labelStyle(.iconOnly)
          .disabled(model.busy)
        }
        ToolbarItem(placement: .topBarTrailing) {
          if selecting { selectionMenu } else { normalMenu }
        }
        if selecting {
          ToolbarItemGroup(placement: .bottomBar) {
            Menu("导出", systemImage: "square.and.arrow.up") {
              Button("导出为 PDF", systemImage: "doc.richtext") { export("exportPDF") }
              Button("导出为 ZIP", systemImage: "doc.zipper") { export("exportZIP") }
            }
            .disabled(!canExport || model.busy)
            Spacer()
            Button("删除", systemImage: "trash", role: .destructive) { confirmDelete = true }
              .disabled(selection.isEmpty || model.busy)
          }
        }
      }
      .onChange(of: allIDs) { _, current in
        selected.formIntersection(current)
        if current.isEmpty { cancelSelection() }
      }
      .alert("删除下载？", isPresented: $confirmDelete) {
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) {
          model.send("delete", Array(selection).sorted(), blocking: true) { cancelSelection() }
        }.disabled(selection.isEmpty)
      } message: {
        Text("将移除所选的 \(selection.count) 项任务和本机下载文件。")
      }
      .alert("无法完成操作", isPresented: Binding(
        get: { model.error != nil },
        set: { if !$0 { model.error = nil } }
      )) {
        Button("好", role: .cancel) {}
      } message: {
        Text(model.error ?? "")
      }
    }
    .tint(model.state.tint)
    .environment(\.colorScheme, model.state.dark ? .dark : .light)
  }

  private var empty: some View {
    ContentUnavailableView {
      Label("暂无下载", systemImage: "arrow.down.to.line")
    } description: {
      Text("在漫画详情页下载章节，\n就能在这里离线阅读。")
    } actions: {
      Button(action: importComic) {
        Label("导入漫画", systemImage: "folder.badge.plus")
          .frame(minHeight: 24)
      }
      .controlSize(.large)
      .buttonStyle(.borderedProminent)
      .disabled(model.busy)
      .accessibilityIdentifier("downloads.import.empty")
    }
  }

  private var normalMenu: some View {
    Menu {
      Button("导入漫画", systemImage: "folder.badge.plus", action: importComic)
      if !model.state.rows.isEmpty {
        Picker("下载排序", selection: Binding(
          get: { model.state.sort }, set: { model.send("sort", $0) }
        )) {
          Text("旧到新").tag("oldestFirst")
          Text("新到旧").tag("newestFirst")
        }
        Button("选择下载", systemImage: "checkmark.circle") { selecting = true }
      }
    } label: {
      Label("更多操作", systemImage: "ellipsis")
    }
    .disabled(model.busy)
    .accessibilityIdentifier("downloads.menu")
  }

  private var selectionMenu: some View {
    Menu {
      Button("全选", systemImage: "checkmark.circle") { selected = allIDs }
      Button("取消全选", systemImage: "circle") { selected.removeAll() }
      Button("反选", systemImage: "arrow.left.arrow.right") { selected = allIDs.subtracting(selected) }
    } label: { Label("选择选项", systemImage: "ellipsis") }
    .disabled(model.busy)
  }

  private var list: some View {
    List(model.state.rows) { row in
      HStack(spacing: 12) {
        if selecting || row.readable {
          Button {
            if selecting {
              if !selected.insert(row.id).inserted { selected.remove(row.id) }
            } else {
              model.send("read", row.id, blocking: true)
            }
          } label: { rowContent(row) }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selection.contains(row.id) ? .isSelected : [])
        } else {
          rowContent(row).accessibilityElement(children: .combine)
        }

        if !selecting, let action = row.action {
          Button(action.name, systemImage: action.icon) { model.send(action.command, row.id) }
            .labelStyle(.iconOnly)
            .font(.title2)
            .frame(minWidth: 44, minHeight: 44)
            .buttonStyle(.borderless)
        }
      }
      .disabled(model.busy)
      .contextMenu {
        if !selecting {
          Button("复制标题", systemImage: "doc.on.doc") {
            UIPasteboard.general.string = row.title
          }
          Button("选择此项", systemImage: "checkmark.circle") {
            selecting = true
            selected.insert(row.id)
          }
          if !row.imported {
            Button("查看详情", systemImage: "info.circle") { model.send("details", row.id, blocking: true) }
          }
        }
      }
    }
    .listStyle(.plain)
  }

  private func rowContent(_ row: DownloadRow) -> some View {
    HStack(spacing: 12) {
      if selecting {
        Image(systemName: selection.contains(row.id) ? "checkmark.circle.fill" : "circle")
          .foregroundStyle(selection.contains(row.id) ? model.state.tint : .secondary)
          .accessibilityHidden(true)
      }
      if !typeSize.isAccessibilitySize {
        CcCachedArtwork(key: row.cacheKey, symbol: "book.closed",
                        loadPath: { await model.cover(row.id) })
          .frame(width: 58, height: 80)
          .clipShape(RoundedRectangle(cornerRadius: 8))
      }
      VStack(alignment: .leading, spacing: 5) {
        Text(row.title)
          .font(.headline)
          .lineLimit(typeSize.isAccessibilitySize ? nil : 3)
        Label {
          Text(row.status.label).foregroundStyle(.primary)
        } icon: {
          Image(systemName: row.status.icon).foregroundStyle(row.status.tint)
        }
        .font(.subheadline)
        if row.imported {
          Text("本地导入").font(.footnote).foregroundStyle(.secondary)
        } else if row.status != .completed {
          let count = row.total > 0 ? "\(row.completed) / \(row.total)" : ""
          let speed = row.status == .downloading ? model.state.speed : ""
          let detail = [count, speed].filter { !$0.isEmpty }.joined(separator: " · ")
          if !detail.isEmpty {
            Text(detail).font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
          }
          if row.status != .queued && row.total > 0 {
            ProgressView(value: Double(row.completed), total: Double(row.total))
              .accessibilityLabel("下载进度")
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if !selecting && row.readable {
        Image(systemName: "chevron.forward").font(.footnote.weight(.medium))
          .foregroundStyle(.tertiary).accessibilityHidden(true)
      }
    }
    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    .padding(.vertical, 4)
    .contentShape(Rectangle())
  }

  private func importComic() { model.send("import", blocking: true) }

  private func cancelSelection() {
    selecting = false
    selected.removeAll()
  }

  private func export(_ type: String) {
    guard canExport else { return }
    model.send(type, Array(selection).sorted(), blocking: true) { cancelSelection() }
  }
}
