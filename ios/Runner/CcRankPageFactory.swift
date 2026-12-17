import Flutter
import SwiftUI
import UIKit

final class CcRankPageFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?) -> FlutterPlatformView {
    RankPlatformView(frame: frame, id: id, arguments: args, messenger: messenger)
  }
}

private final class RankPlatformView: NSObject, FlutterPlatformView {
  let container: RankContainer

  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    let model = RankingModel(id: id, arguments: arguments, messenger: messenger)
    container = RankContainer(frame: frame, model: model)
  }

  func view() -> UIView { container }
}

private final class RankContainer: UIView {
  private let host: UIHostingController<RankingPage>

  init(frame: CGRect, model: RankingModel) {
    host = UIHostingController(rootView: RankingPage(model: model))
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

private struct RankingItem: Identifiable {
  let id: String
  let title: String
  let subtitle: String
  let detail: String
  let spokenViews: String
  let image: String
  let finished: Bool
  let number: Int

  init?(data: [String: Any], index: Int) {
    guard let uid = data["id"] as? String, !uid.isEmpty else { return nil }
    id = uid
    title = data["title"] as? String ?? ""
    subtitle = data["subtitle"] as? String ?? ""
    detail = data["detail"] as? String ?? ""
    spokenViews = data["spokenViews"] as? String ?? ""
    image = data["image"] as? String ?? ""
    finished = data["finished"] as? Bool == true
    number = index + 1
  }

  var spokenLabel: String {
    ["第 \(number) 名", title, subtitle, detail, spokenViews].filter { !$0.isEmpty }.joined(separator: "，")
  }
}

private struct RankingState {
  let tab: Int
  let rows: [RankingItem]
  let loading: Bool
  let error: Bool
  let grid: Bool
  let dark: Bool
  let scale: CGFloat
  let tint: Color

  init(_ args: Any?) {
    let data = args as? [String: Any] ?? [:]
    tab = data["tab"] as? Int ?? 0
    loading = data["loading"] as? Bool == true
    error = data["error"] as? Bool == true
    grid = data["grid"] as? Bool == true
    dark = data["dark"] as? Bool == true
    scale = CGFloat((data["scale"] as? NSNumber)?.doubleValue ?? 1)
    let rgb = (data["tint"] as? NSNumber)?.uint32Value ?? 0x007AFF
    tint = Color(red: Double((rgb >> 16) & 255) / 255,
                 green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
    let items = data["rows"] as? [[String: Any]] ?? []
    var seen = Set<String>()
    rows = items.enumerated().compactMap { index, item in
      guard let row = RankingItem(data: item, index: index), seen.insert(row.id).inserted else { return nil }
      return row
    }
  }
}

private final class RankingModel: ObservableObject {
  @Published var state: RankingState
  private let channel: FlutterMethodChannel

  init(id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    state = RankingState(arguments)
    channel = FlutterMethodChannel(name: "cc_comic/rank/\(id)", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else { return result(FlutterMethodNotImplemented) }
      self?.state = RankingState(call.arguments)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func send(_ method: String, _ value: Any? = nil) {
    channel.invokeMethod(method, arguments: value)
  }

  @MainActor
  func cover(_ id: String) async -> String? {
    await withCheckedContinuation { continuation in
      channel.invokeMethod("cover", arguments: id) { value in
        continuation.resume(returning: value as? String)
      }
    }
  }

  @MainActor
  func refresh(_ tab: Int) async {
    await withCheckedContinuation { continuation in
      channel.invokeMethod("refresh", arguments: tab) { _ in continuation.resume() }
    }
  }
}

private struct RankingPage: View {
  @ObservedObject var model: RankingModel
  @State private var selected: Int
  @Environment(\.dynamicTypeSize) private var textSize
  private let labels = ["日榜", "周榜", "月榜", "骑士榜"]

  init(model: RankingModel) {
    self.model = model
    _selected = State(initialValue: model.state.tab)
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        Group {
          if textSize.isAccessibilitySize {
            picker.pickerStyle(.menu).frame(minHeight: 44)
          } else {
            picker.pickerStyle(.segmented)
          }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        // Native page swipes retain the original four-way navigation.
        TabView(selection: $selected) {
          ForEach(labels.indices, id: \.self) { index in
            RankingContent(model: model, index: index).tag(index)
          }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
      }
      .navigationTitle("排行榜")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("返回", systemImage: "chevron.backward") { model.send("back") }
            .labelStyle(.iconOnly)
            .accessibilityIdentifier("rank.back")
        }
      }
    }
    .tint(model.state.tint)
    .environment(\.colorScheme, model.state.dark ? .dark : .light)
    .onChange(of: selected) { _, index in model.send("tab", index) }
  }

  private var picker: some View {
    Picker("榜单", selection: $selected) {
      ForEach(labels.indices, id: \.self) { index in Text(labels[index]).tag(index) }
    }
    .labelsHidden()
    .accessibilityIdentifier("rank.picker")
  }
}

private struct RankingContent: View {
  @ObservedObject var model: RankingModel
  let index: Int
  @Environment(\.dynamicTypeSize) private var textSize
  @State private var topID: String?
  private var state: RankingState { model.state }
  private var knight: Bool { index == 3 }

  var body: some View {
    if state.tab != index || (state.loading && state.rows.isEmpty) {
      ProgressView("正在加载榜单")
    } else if state.rows.isEmpty {
      ContentUnavailableView {
        Label(state.error ? "榜单加载失败" : "暂无排行", systemImage: state.error ? "wifi.exclamationmark" : "chart.bar")
      } description: {
        Text(state.error ? "请检查网络连接后重试。" : "可以切换到其他榜单看看。")
      } actions: {
        Button(state.error ? "重试" : "刷新") { model.send("retry", index) }
          .buttonStyle(.bordered).controlSize(.large)
      }
    } else {
      ScrollView {
        if state.error {
          Button("刷新失败，点按重试") { model.send("retry", index) }
            .frame(minHeight: 44)
        }
        if state.grid && !textSize.isAccessibilitySize {
          LazyVGrid(columns: [GridItem(.adaptive(minimum: max(88, 104 * state.scale)), spacing: 12, alignment: .top)], spacing: 16) {
            ForEach(state.rows) { item in coverTile(item) }
          }
          .scrollTargetLayout()
        } else {
          LazyVStack(spacing: 0) {
            ForEach(state.rows) { item in
              row(item)
              if item.id != state.rows.last?.id {
                Divider().padding(.leading, textSize.isAccessibilitySize ? 0 : (knight ? 92 : 108))
              }
            }
          }
          .scrollTargetLayout()
        }
      }
      .contentMargins(.horizontal, 16, for: .scrollContent)
      .contentMargins(.bottom, 16, for: .scrollContent)
      .scrollPosition(id: $topID, anchor: .top)
      .refreshable { await model.refresh(index) }
    }
  }

  private func artwork(_ item: RankingItem) -> some View {
    CcCachedArtwork(key: item.image, symbol: knight ? "person.fill" : "book.closed") {
      await model.cover(item.id)
    }
    .clipShape(RoundedRectangle(cornerRadius: knight ? 24 : 9, style: .continuous))
  }

  private func row(_ item: RankingItem) -> some View {
    Button {
      model.send("open", item.id)
    } label: {
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 10) {
          Text("\(item.number)")
            .font(.headline.monospacedDigit())
            .foregroundStyle(item.number <= 3 ? model.state.tint : Color.secondary)
            .frame(minWidth: 24)
          artwork(item).frame(width: knight ? 48 : 64, height: knight ? 48 : 90)
          if !textSize.isAccessibilitySize { details(item) }
          Spacer(minLength: 0)
          Image(systemName: "chevron.forward")
            .font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
        }
        if textSize.isAccessibilitySize { details(item) }
      }
      .padding(.vertical, 10)
      .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(item.spokenLabel)
  }

  private func details(_ item: RankingItem) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(item.title).font(.headline).lineLimit(textSize.isAccessibilitySize ? nil : 2)
      if !item.subtitle.isEmpty {
        Text(item.subtitle).font(.subheadline).foregroundStyle(.secondary)
          .lineLimit(textSize.isAccessibilitySize ? nil : 2)
      }
      if !item.detail.isEmpty {
        Text(item.detail).font(.footnote).foregroundStyle(.secondary)
          .lineLimit(textSize.isAccessibilitySize ? nil : 2)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func coverTile(_ item: RankingItem) -> some View {
    Button {
      model.send("open", item.id)
    } label: {
      VStack(alignment: .leading, spacing: 6) {
        artwork(item).aspectRatio(1 / 1.4, contentMode: .fit)
          .overlay(alignment: .bottomLeading) {
            if item.finished {
              Text("完结").font(.caption2.bold()).foregroundStyle(.white)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.black.opacity(0.75), in: .capsule)
                .padding(6)
            }
          }
        Text("\(item.number)  \(item.title)").font(.subheadline.weight(.medium))
          .multilineTextAlignment(.leading).lineLimit(2)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(item.spokenLabel)
  }
}
