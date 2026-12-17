import Flutter
import SwiftUI
import UIKit

final class CcSettingsPageFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcSettingsPageView(frame: frame, id: viewId, arguments: args, messenger: messenger)
  }
}

private final class PageModel: ObservableObject {
  @Published var state: [String: Any]
  let channel: FlutterMethodChannel

  init(id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    state = arguments as? [String: Any] ?? [:]
    channel = FlutterMethodChannel(name: "cc_comic/settings_page/\(id)", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let data = call.arguments as? [String: Any] else {
        return result(FlutterMethodNotImplemented)
      }
      if let self, !NSDictionary(dictionary: self.state).isEqual(to: data) {
        self.state = data
      }
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func send(_ id: String, _ value: Any? = nil) {
    var payload: [String: Any] = ["id": id]
    if let value { payload["value"] = value }
    channel.invokeMethod("selected", arguments: payload)
  }

  @MainActor
  func request(_ id: String) async {
    await withCheckedContinuation { (completion: CheckedContinuation<Void, Never>) in
      channel.invokeMethod("request", arguments: id) { _ in completion.resume() }
    }
  }

  func string(_ key: String) -> String { state[key] as? String ?? "" }
  func bool(_ key: String) -> Bool { state[key] as? Bool == true }
  func list(_ key: String) -> [String] { state[key] as? [String] ?? [] }
  var tint: Color {
    guard let rgb = (state["tint"] as? NSNumber)?.uint32Value else { return .accentColor }
    return Color(
      red: Double((rgb >> 16) & 255) / 255,
      green: Double((rgb >> 8) & 255) / 255,
      blue: Double(rgb & 255) / 255
    )
  }
}

/// Attach the hosting controller to the actual Flutter view controller, not a
/// global window. SwiftUI then receives safe-area, alert and trait updates.
private final class PageContainer: UIView {
  let host: UIHostingController<SettingsPage>

  init(frame: CGRect, model: PageModel) {
    host = UIHostingController(rootView: SettingsPage(model: model))
    super.init(frame: frame)
    backgroundColor = .systemGroupedBackground
    host.view.backgroundColor = .systemGroupedBackground
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError() }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    guard window != nil else {
      detach()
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

  private func detach() {
    guard host.parent != nil else { return }
    host.willMove(toParent: nil)
    host.view.removeFromSuperview()
    host.removeFromParent()
  }
}

private final class CcSettingsPageView: NSObject, FlutterPlatformView {
  private let container: PageContainer
  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    let model = PageModel(id: id, arguments: arguments, messenger: messenger)
    container = PageContainer(frame: frame, model: model)
    super.init()
  }
  func view() -> UIView { container }
}

private struct SettingsPage: View {
  @ObservedObject var model: PageModel
  var body: some View {
    NavigationStack {
      Group {
        switch model.string("page") {
        case "api": ServerPage(model: model)
        case "blocked": FilterPage(model: model)
        case "notifications": NotificationsPage(model: model)
        default: AboutPage(model: model)
        }
      }
      .navigationTitle(model.string("title"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("返回", systemImage: "chevron.backward") { model.send("back") }
            .labelStyle(.iconOnly)
            .accessibilityIdentifier("settings.back")
        }
      }
    }
    .tint(model.tint)
    .environment(\.colorScheme, model.bool("dark") ? .dark : .light)
  }
}

private struct AboutPage: View {
  @ObservedObject var model: PageModel
  private static let icon: UIImage? = {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/icons/ios/AppIcon.png")
    return UIImage(named: key)
  }()

  var body: some View {
    List {
      Section {
        VStack(spacing: 6) {
          if let icon = Self.icon {
            Image(uiImage: icon).resizable().scaledToFit()
              .frame(width: 84, height: 84)
              .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
              .accessibilityHidden(true)
              .padding(.bottom, 6)
          }
          Text("CC Comic").font(.title2.bold())
          Text("版本 \(model.string("version"))")
            .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .listRowBackground(Color.clear)
      }
      Section("更新") {
        Toggle(isOn: Binding(
          get: { model.bool("automatic") },
          set: { model.send("automatic", $0) }
        )) {
          Label("启动时检查更新", systemImage: "bell")
        }
        Button {
          model.send("check")
        } label: {
          HStack {
            Label {
              VStack(alignment: .leading, spacing: 3) {
                Text("检查更新")
                if !model.string("status").isEmpty {
                  Text(model.string("status")).font(.footnote).foregroundStyle(.secondary)
                }
              }
            } icon: { Image(systemName: "arrow.clockwise") }
            Spacer()
            if model.bool("checking") { ProgressView().accessibilityLabel("正在检查") }
          }
        }
        .disabled(model.bool("checking"))
      }
      Section {
        link("GitHub 仓库", model.string("repository"), "chevron.left.forwardslash.chevron.right", "repository")
        link("iOS 构建记录", "在 GitHub Actions 查看未签名 IPA", "arrow.down.circle", "builds")
      } header: {
        Text("项目")
      } footer: {
        Text("基于 HaKa Comic 开发，遵循 GPL-3.0 协议。")
      }
    }
    .listStyle(.insetGrouped)
    .contentMargins(.top, 12, for: .scrollContent)
  }

  private func link(_ title: String, _ subtitle: String, _ icon: String, _ action: String) -> some View {
    Button { model.send(action) } label: {
      HStack {
        Label {
          VStack(alignment: .leading, spacing: 3) {
            Text(title).foregroundStyle(.primary)
            Text(subtitle).font(.footnote).foregroundStyle(.secondary)
          }
        } icon: { Image(systemName: icon).foregroundStyle(.tint) }
        Spacer()
        Image(systemName: "arrow.up.right").font(.footnote).foregroundStyle(.secondary)
          .accessibilityHidden(true)
      }
      .frame(minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint("在浏览器中打开")
  }
}

private struct ServerPage: View {
  @ObservedObject var model: PageModel
  var body: some View {
    List {
      Section {
        ForEach(model.list("servers"), id: \.self) { server in
          let selected = model.string("selection") == server
          let direct = server == "picacomic"
          Button { model.send("server", server) } label: {
            HStack(spacing: 14) {
              Image(systemName: direct ? "globe" : "network")
                .font(.title3).foregroundStyle(.tint).accessibilityHidden(true)
              VStack(alignment: .leading, spacing: 4) {
                Text(direct ? "官方直连" : "CDN 中转")
                Text(server).font(.subheadline).foregroundStyle(.secondary)
              }
              Spacer()
              if selected {
                Image(systemName: "checkmark").font(.body.weight(.semibold))
                  .foregroundStyle(.tint).accessibilityHidden(true)
              }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityAddTraits(selected ? .isSelected : [])
          .accessibilityIdentifier("server.\(server)")
        }
      } header: {
        Text("选择连接方式")
      } footer: {
        Text("加载失败时，可以切换到另一条线路再试。")
      }
    }
    .listStyle(.insetGrouped)
  }
}

private struct FilterPage: View {
  @ObservedObject var model: PageModel
  @State private var group = 0
  @State private var editing = false
  @State private var input = ""

  private var kind: String { group == 1 ? "Tag" : "Word" }
  private var label: String { group == 1 ? "标签" : "关键词" }
  private var entries: [String] { model.list(group == 1 ? "tags" : "words") }
  private var selected: Set<String> { Set(model.list("selected")) }

  var body: some View {
    // Keep the mode switch within reach even at the end of a long list.
    VStack(spacing: 0) {
      Picker("屏蔽方式", selection: $group) {
        Text("分类").tag(0)
        Text("标签").tag(1)
        Text("标题关键词").tag(2)
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .padding(.horizontal, 16)
      .padding(.vertical, 8)

      if group != 0 && entries.isEmpty {
        ContentUnavailableView {
          Label("暂无屏蔽\(label)", systemImage: group == 1 ? "tag" : "text.magnifyingglass")
        } description: {
          Text("添加后，含有这些\(label)的漫画会在列表中隐藏。")
        } actions: {
          Button("添加\(label)", action: add)
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(model.bool("saving"))
        }
      } else {
        List {
          if group == 0 {
            Section(selected.isEmpty ? "选择要屏蔽的分类" : "已屏蔽 \(selected.count) 项") {
              ForEach(model.list("categories"), id: \.self) { name in
                let checked = selected.contains(name)
                Button { model.send("category", name) } label: {
                  HStack {
                    Text(name)
                    Spacer()
                    if checked {
                      Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                    }
                  }
                  .frame(minHeight: 44)
                  .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets(top: 3, leading: 16, bottom: 3, trailing: 16))
                .accessibilityAddTraits(checked ? .isSelected : [])
              }
            }
          } else {
            Section("已屏蔽 \(entries.count) 项") {
              ForEach(entries, id: \.self) { value in
                Text(value).swipeActions(allowsFullSwipe: false) {
                  Button("删除", role: .destructive) { model.send("delete\(kind)", value) }
                    .disabled(model.bool("saving"))
                }
              }
            }
          }
        }
        .id(group)
        .listStyle(.insetGrouped)
        .contentMargins(.top, 12, for: .scrollContent)
      }
    }
    .background(Color(uiColor: .systemGroupedBackground))
    .toolbar {
      if group != 0 && !entries.isEmpty {
        ToolbarItem(placement: .topBarTrailing) {
          Button("添加\(label)", systemImage: "plus", action: add)
            .labelStyle(.iconOnly)
            .disabled(model.bool("saving"))
        }
      }
    }
    .alert("添加\(label)", isPresented: $editing) {
      TextField("输入\(label)", text: $input)
        .textInputAutocapitalization(.never).autocorrectionDisabled()
      Button("取消", role: .cancel) {}
      Button("添加") { model.send("add\(kind)", input) }
        .disabled(!(2...20).contains(input.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count))
    } message: {
      Text("请输入 2 至 20 个字符。")
    }
  }

  private func add() {
    input = ""
    editing = true
  }
}

private struct NotificationsPage: View {
  @ObservedObject var model: PageModel

  private var items: [[String: Any]] { model.state["items"] as? [[String: Any]] ?? [] }
  private var status: String { model.string("status") }

  private struct Notice: Identifiable {
    let id: String
    let data: [String: Any]

    init?(_ data: [String: Any]) {
      guard let id = data["id"] as? String else { return nil }
      self.id = id
      self.data = data
    }
  }

  var body: some View {
    List {
      if !items.isEmpty {
        Section {
          ForEach(items.compactMap(Notice.init)) { item in
            row(item.data)
          }
        } footer: {
          footer
        }
      }
    }
    .listStyle(.insetGrouped)
    .scrollBounceBehavior(.always)
    .refreshable { await model.request("refresh") }
    .overlay {
      switch status {
      case "loading":
        ProgressView("正在加载通知")
      case "error":
        ContentUnavailableView {
          Label("无法加载通知", systemImage: "wifi.slash")
        } description: {
          Text("检查网络连接后再试。")
        } actions: {
          Button("重试") { Task { await model.request("refresh") } }
            .buttonStyle(.borderedProminent)
        }
      case "empty":
        ContentUnavailableView("暂无通知", systemImage: "bell", description: Text("新通知会显示在这里。下拉可刷新。"))
          .allowsHitTesting(false)
      default:
        EmptyView()
      }
    }
  }

  @ViewBuilder
  private var footer: some View {
    if model.bool("loading") {
      ProgressView("正在加载通知").frame(maxWidth: .infinity).padding(.vertical, 8)
    } else if model.bool("appendError") {
      Button("加载失败，点按重试") { Task { await model.request("retryAppend") } }
        .frame(maxWidth: .infinity).frame(minHeight: 44)
    } else if model.bool("hasMore") {
      Button("加载更多") { Task { await model.request("more") } }
        .frame(maxWidth: .infinity).frame(minHeight: 44)
        .task(id: items.count) { await model.request("more") }
    } else {
      Text("已显示全部通知").frame(maxWidth: .infinity).padding(.vertical, 8)
    }
  }

  private func row(_ item: [String: Any]) -> some View {
    let system = item["system"] as? Bool == true
    let title = item["title"] as? String ?? ""
    let content = item["content"] as? String ?? ""
    let time = item["time"] as? String ?? ""
    return HStack(alignment: .top, spacing: 12) {
      Image(systemName: system ? "bell.badge" : "person.crop.circle")
        .font(.title3)
        .foregroundStyle(.tint)
        .frame(width: 30, height: 30)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        if !title.isEmpty { Text(title).font(.headline) }
        if !content.isEmpty && content != title {
          Text(content).font(.body)
        }
        if !time.isEmpty {
          Text(time).font(.footnote).foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}
