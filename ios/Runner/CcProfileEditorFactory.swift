import Flutter
import UIKit

final class CcProfileEditorFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcProfileEditorView(frame: frame, viewId: viewId, snapshot: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

private final class CcProfileEditorView: NSObject, FlutterPlatformView, UITableViewDataSource, UITableViewDelegate {
  private enum Action: String { case editAvatar, editSlogan, retry }
  private enum Kind { case avatar, value, bio, status, loading }
  private struct Row {
    let title: String
    var value: String? = nil
    var action: Action? = nil
    var kind: Kind = .value
  }
  private struct Section {
    var title: String? = nil
    let rows: [Row]
  }

  private let table: UITableView
  private let channel: FlutterMethodChannel
  private var sections: [Section] = []
  private var lastSnapshot: NSDictionary?
  private var avatar: UIImage?
  private var busy = false

  init(frame: CGRect, viewId: Int64, snapshot: [String: Any], messenger: FlutterBinaryMessenger) {
    table = UITableView(frame: frame, style: .insetGrouped)
    channel = FlutterMethodChannel(name: "cc_comic/profile_editor/\(viewId)", binaryMessenger: messenger)
    super.init()
    table.backgroundColor = .systemGroupedBackground
    table.contentInsetAdjustmentBehavior = .never
    table.contentInset.top = 12
    table.contentInset.bottom = 12
    table.sectionHeaderTopPadding = 0
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 54
    table.dataSource = self
    table.delegate = self
    apply(snapshot)

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let snapshot = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.apply(snapshot)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }
  func view() -> UIView { table }

  private func apply(_ snapshot: [String: Any]) {
    let dictionary = snapshot as NSDictionary
    guard dictionary != lastSnapshot else { return }
    lastSnapshot = dictionary
    table.overrideUserInterfaceStyle = snapshot["dark"] as? Bool == true ? .dark : .light
    table.semanticContentAttribute = snapshot["rtl"] as? Bool == true ? .forceRightToLeft : .forceLeftToRight
    busy = snapshot["busy"] as? Bool == true
    avatar = (snapshot["avatar"] as? FlutterStandardTypedData)
      .flatMap { UIImage(data: $0.data) }
      .map(Self.roundedAvatar)

    switch snapshot["status"] as? String {
    case "ready":
      let raw = snapshot["fields"] as? [[String: String]] ?? []
      let values = raw.filter { $0["action"] == nil }.compactMap { field -> Row? in
        guard let title = field["title"], let value = field["value"] else { return nil }
        return Row(title: title, value: value)
      }
      let bio = raw.first { $0["action"] == Action.editSlogan.rawValue }
      sections = [
        Section(rows: [Row(
          title: snapshot["name"] as? String ?? "个人头像",
          value: busy ? "处理中…" : "更换头像",
          action: .editAvatar,
          kind: .avatar
        )]),
        Section(title: "账号资料", rows: values),
        Section(title: "个人简介", rows: [Row(
          title: bio?["title"] ?? "自我介绍",
          value: bio?["value"] ?? "未填写",
          action: .editSlogan,
          kind: .bio
        )]),
      ]
    case "failed":
      sections = [Section(rows: [
        Row(title: "暂时无法加载资料", value: "轻点重试", action: .retry, kind: .status),
      ])]
    case "guest":
      sections = [Section(rows: [Row(title: "请登录后查看个人资料", kind: .status)])]
    default:
      sections = [Section(rows: [Row(title: "正在加载资料…", kind: .loading)])]
    }
    table.reloadData()
  }

  private static func roundedAvatar(_ image: UIImage) -> UIImage {
    let size: CGFloat = 62
    return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { _ in
      UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: size, height: size)).addClip()
      let ratio = max(size / max(image.size.width, 1), size / max(image.size.height, 1))
      let width = image.size.width * ratio
      let height = image.size.height * ratio
      image.draw(in: CGRect(x: (size - width) / 2, y: (size - height) / 2, width: width, height: height))
    }.withRenderingMode(.alwaysOriginal)
  }

  func numberOfSections(in tableView: UITableView) -> Int { sections.count }

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    sections[section].rows.count
  }

  func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
    sections[section].title
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let row = sections[indexPath.section].rows[indexPath.row]
    let large = tableView.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    var content = row.kind == .value && !large && (row.value?.count ?? 0) <= 27
      ? UIListContentConfiguration.valueCell()
      : UIListContentConfiguration.subtitleCell()
    content.text = row.title
    content.secondaryText = row.value
    content.textProperties.numberOfLines = 0
    content.secondaryTextProperties.numberOfLines = row.kind == .bio && !large ? 3 : 0

    let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
    if row.kind == .avatar {
      content.directionalLayoutMargins.top = 12
      content.directionalLayoutMargins.bottom = 12
      content.image = avatar ?? UIImage(
        systemName: "person.crop.circle.fill",
        withConfiguration: UIImage.SymbolConfiguration(pointSize: 59)
      )
      content.imageProperties.reservedLayoutSize = CGSize(width: 62, height: 62)
      content.imageProperties.maximumSize = CGSize(width: 62, height: 62)
      content.imageProperties.tintColor = .secondaryLabel
      content.imageToTextPadding = 14
      content.textProperties.font = .preferredFont(forTextStyle: .headline)
      content.secondaryTextProperties.color = busy ? .secondaryLabel : tableView.tintColor
    }

    let selectable = row.action != nil && !busy
    cell.contentConfiguration = content
    cell.selectionStyle = selectable ? .default : .none
    if selectable {
      cell.accessoryType = .disclosureIndicator
      cell.accessibilityTraits.insert(.button)
      if row.kind == .bio { cell.accessibilityHint = "编辑自我介绍" }
    } else if row.kind == .loading || (row.kind == .avatar && busy) {
      let spinner = UIActivityIndicatorView(style: .medium)
      spinner.startAnimating()
      cell.accessoryView = spinner
    }
    return cell
  }

  func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
    guard !busy, sections[indexPath.section].rows[indexPath.row].action != nil else { return nil }
    return indexPath
  }

  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    guard !busy, let action = sections[indexPath.section].rows[indexPath.row].action else { return }
    channel.invokeMethod("action", arguments: action.rawValue)
  }
}
