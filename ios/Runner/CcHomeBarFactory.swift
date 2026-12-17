import Flutter
import UIKit

final class CcHomeBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcHomeBarView(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcHomeBarView: NSObject, FlutterPlatformView, UITabBarDelegate, UINavigationBarDelegate {
  private let container: UIView
  private let channel: FlutterMethodChannel
  private let navigationBar: UINavigationBar?
  private let tabBar: UITabBar?
  private var navigationIndex: Int?

  init(frame: CGRect, viewId: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    let args = arguments as? [String: Any] ?? [:]
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/ios_home_bar/\(viewId)", binaryMessenger: messenger)
    let isNavigation = args["kind"] as? String == "navigation"
    navigationBar = isNavigation ? UINavigationBar() : nil
    tabBar = isNavigation ? nil : UITabBar()
    super.init()
    container.backgroundColor = .clear

    if let navigationBar {
      navigationBar.delegate = self
      navigationBar.items = [UINavigationItem()]
      attach(navigationBar)
    }
    if let tabBar {
      tabBar.delegate = self
      let categories = UITabBarItem(title: "分类", image: UIImage(systemName: "square.grid.2x2"),
        selectedImage: UIImage(systemName: "square.grid.2x2.fill"))
      categories.tag = 0
      let mine = UITabBarItem(title: "我的", image: UIImage(systemName: "person"),
        selectedImage: UIImage(systemName: "person.fill"))
      mine.tag = 1
      tabBar.items = [categories, mine]
      // 不设置背景、边框或 selectionIndicatorImage，保留系统浮动玻璃外观。
      attach(tabBar)
    }
    update(args)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let args = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.update(args)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { container }

  private func attach(_ bar: UIView) {
    bar.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(bar)
    NSLayoutConstraint.activate([
      bar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      bar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      bar.topAnchor.constraint(equalTo: container.topAnchor),
      bar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
  }

  private func action(_ title: String, _ symbol: String, _ route: String) -> UIAction {
    UIAction(title: title, image: UIImage(systemName: symbol)) { [weak self] _ in
      self?.channel.invokeMethod("action", arguments: route)
    }
  }

  // 保持搜索、通知一步可达，低频操作交给系统菜单。切换明暗时不要重建已打开的菜单。
  private func configureNavigation(_ item: UINavigationItem, index: Int) {
    guard index != navigationIndex else { return }
    navigationIndex = index
    let search = UIBarButtonItem(primaryAction: action("搜索", "magnifyingglass", "/search"))
    search.accessibilityLabel = "搜索"
    let alerts = UIBarButtonItem(primaryAction: action("通知", "bell", "/notifications"))
    alerts.accessibilityLabel = "通知"
    var actions: [UIMenuElement] = []
    if index == 0 {
      actions.append(action("编辑分类", "slider.horizontal.3", "/visible_categories"))
    } else {
      actions.append(action("最近浏览", "clock", "/history"))
      actions.append(action("我的下载", "arrow.down.circle", "/downloads"))
    }
    actions.append(action("设置", "gearshape", "/settings"))
    let more = UIBarButtonItem(
      image: UIImage(systemName: "ellipsis"),
      menu: UIMenu(children: actions)
    )
    more.accessibilityLabel = index == 0 ? "更多分类操作" : "更多个人操作"
    item.leftBarButtonItem = alerts
    item.rightBarButtonItems = [more, search]
  }

  private func update(_ args: [String: Any]) {
    container.overrideUserInterfaceStyle = args["dark"] as? Bool == true ? .dark : .light
    if let item = navigationBar?.topItem {
      item.title = args["title"] as? String
      configureNavigation(item, index: args["selectedIndex"] as? Int ?? 0)
    }
    if let index = args["selectedIndex"] as? Int, let tabBar,
      let items = tabBar.items, items.indices.contains(index) {
      tabBar.selectedItem = items[index]
    }
    if let argb = args["tint"] as? NSNumber {
      let value = argb.uint32Value
      let tint = UIColor(red: CGFloat((value >> 16) & 255) / 255,
        green: CGFloat((value >> 8) & 255) / 255, blue: CGFloat(value & 255) / 255,
        alpha: CGFloat((value >> 24) & 255) / 255)
      // 只给可操作项着色，导航栏背景保持系统管理。
      navigationBar?.tintColor = tint
      tabBar?.tintColor = tint
    }
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("selected", arguments: item.tag)
  }

  func position(for bar: UIBarPositioning) -> UIBarPosition {
    bar is UINavigationBar ? .topAttached : .bottom
  }
}

// One native table for the Mine tab; Flutter owns the account, counts and routes.
final class CcMineFactory: NSObject, FlutterPlatformViewFactory {
  static let pluginKey = "CcMineFactory"
  static let viewType = "cc_comic/mine"
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcMineTable(frame: frame, id: viewId, initial: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

private final class CcMineCell: UITableViewCell {
  override func layoutSubviews() {
    super.layoutSubviews()
    let list = (contentView as? UIListContentView)
      ?? contentView.subviews.compactMap { $0 as? UIListContentView }.first
    guard let list, let text = list.textLayoutGuide else { return }
    let label = list.convert(text.layoutFrame, to: self)
    guard label.width > 0 else { return }
    let inset: UIEdgeInsets
    if effectiveUserInterfaceLayoutDirection == .rightToLeft {
      inset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: max(0, bounds.maxX - label.maxX))
    } else {
      inset = UIEdgeInsets(top: 0, left: max(0, label.minX - bounds.minX), bottom: 0, right: 0)
    }
    if separatorInset != inset { separatorInset = inset }
  }
}

private final class CcMineTable: NSObject, FlutterPlatformView, UITableViewDataSource, UITableViewDelegate {
  private enum Row: String {
    case profile, history, favorites, localFavorites, downloads, comments, notifications, settings, about

    var appearance: (title: String, symbol: String, tint: UIColor, foreground: UIColor) {
      switch self {
      case .profile: return ("我的账号", "person.crop.circle.fill", .systemGray, .white)
      case .history: return ("最近浏览", "clock", .systemOrange, .black)
      case .favorites: return ("收藏漫画", "star.fill", .systemYellow, .black)
      case .localFavorites: return ("本地收藏夹", "folder.fill", .systemBlue, .white)
      case .downloads: return ("我的下载", "arrow.down", .systemGreen, .black)
      case .comments: return ("我的评论", "text.bubble.fill", .systemTeal, .black)
      case .notifications: return ("通知", "bell.fill", .systemRed, .white)
      case .settings: return ("设置", "gearshape.fill", .systemGray, .white)
      case .about: return ("关于 CC Comic", "info.circle", .systemIndigo, .white)
      }
    }
  }

  private let sectionRows: [(String?, [Row])] = [
    (nil, [.profile]),
    ("阅读资料库", [.history, .favorites, .localFavorites, .downloads]),
    ("我的活动", [.comments, .notifications]),
    ("应用", [.settings, .about]),
  ]
  private static let activityRowHeight: CGFloat = 60
  private let table: UITableView
  private let channel: FlutterMethodChannel
  private var snapshot: [String: Any] = [:]
  private var avatarData: Data?
  private var avatar: UIImage?

  init(frame: CGRect, id: Int64, initial: [String: Any], messenger: FlutterBinaryMessenger) {
    table = UITableView(frame: frame, style: .insetGrouped)
    channel = FlutterMethodChannel(name: "cc_comic/mine/\(id)", binaryMessenger: messenger)
    super.init()
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 51
    table.contentInsetAdjustmentBehavior = .never
    table.backgroundColor = .systemGroupedBackground
    table.register(CcMineCell.self, forCellReuseIdentifier: "mineRow")
    table.register(CcMineCell.self, forCellReuseIdentifier: "mineProfile")
    table.dataSource = self
    table.delegate = self
    let refresh = UIRefreshControl()
    refresh.addTarget(self, action: #selector(refreshRows), for: .valueChanged)
    table.refreshControl = refresh

    update(initial)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(nil); return }
      switch call.method {
      case "update":
        if let update = call.arguments as? [String: Any] { self.update(update) }
      case "scrollToTop":
        let origin = CGPoint(x: -self.table.adjustedContentInset.left, y: -self.table.adjustedContentInset.top)
        self.table.setContentOffset(origin, animated: call.arguments as? Bool == true)
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { table }

  private func update(_ arguments: [String: Any]) {
    guard !(snapshot as NSDictionary).isEqual(to: arguments) else { return }
    snapshot = arguments
    table.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    table.semanticContentAttribute = arguments["rightToLeft"] as? Bool == true ? .forceRightToLeft : .forceLeftToRight
    let bottom = CGFloat((arguments["bottomClearance"] as? NSNumber)?.doubleValue ?? 0)
    table.contentInset.bottom = max(0, bottom)
    table.verticalScrollIndicatorInsets.bottom = max(0, bottom)
    let data = (arguments["avatar"] as? FlutterStandardTypedData)?.data
    if avatarData != data {
      avatarData = data
      avatar = data.flatMap { UIImage(data: $0) }
    }
    UIView.performWithoutAnimation { table.reloadData() }
  }

  @objc private func refreshRows() {
    channel.invokeMethod("action", arguments: "refresh") { [weak self] _ in
      self?.table.refreshControl?.endRefreshing()
    }
  }

  func numberOfSections(in tableView: UITableView) -> Int { sectionRows.count }

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    sectionRows[section].1.count
  }

  func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
    sectionRows[section].0
  }

  func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
    let row = sectionRows[indexPath.section].1[indexPath.row]
    let type = tableView.traitCollection.preferredContentSizeCategory
    // Same single-line commands, same height. Let UIKit grow the rows for
    // especially large text rather than clipping the label or hit area.
    if (row == .comments || row == .notifications),
       !type.isAccessibilityCategory, type != .extraExtraExtraLarge {
      return Self.activityRowHeight
    }
    return UITableView.automaticDimension
  }

  private func count(_ name: String) -> String? {
    if let count = snapshot[name] as? NSNumber { return count.intValue.formatted() }
    if snapshot[name + "Failed"] as? Bool == true { return "暂不可用" }
    if snapshot[name + "Loading"] as? Bool == true { return "正在载入" }
    return nil
  }

  private var profileState: String { snapshot["profile"] as? String ?? "loading" }

  private func action(for row: Row) -> String? {
    guard row == .profile else { return row.rawValue }
    switch profileState {
    case "ready": return "profile"
    case "guest": return "signIn"
    case "failed": return "retryProfile"
    default: return nil
    }
  }

  private func rowIcon(_ row: Row) -> UIImage {
    let appearance = row.appearance
    let size = CGSize(width: 29, height: 29)
    let traits = table.traitCollection
    let tile = UIGraphicsImageRenderer(size: size).image { _ in
      appearance.tint.resolvedColor(with: traits).setFill()
      UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 7).fill()
      let configuration = UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
      if let glyph = UIImage(systemName: appearance.symbol, withConfiguration: configuration)?
        .withTintColor(appearance.foreground, renderingMode: .alwaysOriginal) {
        let point = CGPoint(x: (size.width - glyph.size.width) / 2, y: (size.height - glyph.size.height) / 2)
        glyph.draw(at: point)
      }
    }
    return tile.withRenderingMode(.alwaysOriginal)
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let row = sectionRows[indexPath.section].1[indexPath.row]
    // The taller avatar layout must never share its reusable sizing with menu rows.
    let identifier = row == .profile ? "mineProfile" : "mineRow"
    let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath)
    let action = action(for: row)
    var content = row == .profile ? cell.defaultContentConfiguration() : UIListContentConfiguration.valueCell()
    if row == .profile {
      content.prefersSideBySideTextAndSecondaryText = false
      content.textProperties.font = UIFont.preferredFont(forTextStyle: .title2)
      content.secondaryTextProperties.font = UIFont.preferredFont(forTextStyle: .subheadline)
      content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 15, leading: 16, bottom: 15, trailing: 16)
      content.imageToTextPadding = 14
      content.imageProperties.maximumSize = CGSize(width: 56, height: 56)
      content.imageProperties.reservedLayoutSize = CGSize(width: 56, height: 56)
      content.imageProperties.cornerRadius = 28
      let placeholder = UIImage(systemName: "person.crop.circle.fill",
        withConfiguration: UIImage.SymbolConfiguration(pointSize: 52, weight: .regular))
      content.image = avatar ?? placeholder
      content.imageProperties.tintColor = .secondaryLabel
      switch profileState {
      case "ready":
        content.text = snapshot["name"] as? String ?? row.appearance.title
        content.secondaryText = snapshot["profileDetail"] as? String
      case "guest":
        content.text = "登录 CC Comic"
        content.secondaryText = "查看你的收藏、评论与通知"
      case "failed":
        content.text = "个人资料暂不可用"
        content.secondaryText = "点按重新加载"
      default:
        content.text = row.appearance.title
        content.secondaryText = "正在加载个人资料…"
      }
    } else {
      content.text = row.appearance.title
      content.image = rowIcon(row)
      content.imageToTextPadding = 12
      if row == .history { content.secondaryText = count("history") }
      if row == .favorites { content.secondaryText = count("favorites") }
    }

    content.textProperties.numberOfLines = 0
    content.secondaryTextProperties.numberOfLines = 0
    content.textProperties.adjustsFontForContentSizeCategory = true
    content.secondaryTextProperties.adjustsFontForContentSizeCategory = true
    content.secondaryTextProperties.color = .secondaryLabel
    cell.contentConfiguration = content
    cell.accessoryType = action == nil ? .none : .disclosureIndicator
    cell.selectionStyle = action == nil ? .none : .default
    cell.isAccessibilityElement = true
    cell.accessibilityLabel = content.text
    cell.accessibilityValue = content.secondaryText
    cell.accessibilityTraits = action == nil ? .staticText : .button
    return cell
  }

  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    let row = sectionRows[indexPath.section].1[indexPath.row]
    if let action = action(for: row) { channel.invokeMethod("action", arguments: action) }
  }
}

final class CcDiscoveryFactory: NSObject, FlutterPlatformViewFactory {
  static let pluginKey = "CcDiscoveryFactory"
  static let viewType = "cc_comic/discovery"
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcDiscoveryTable(frame: frame, id: viewId, initial: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

private final class CcDiscoveryTable: NSObject, FlutterPlatformView, UITableViewDataSource, UITableViewDelegate {
  private enum DisplayStyle { case resume, category, action, status }
  private struct Row {
    let title: String
    var detail: String? = nil
    var icon: String? = nil
    var imageToken: String? = nil
    var style: DisplayStyle = .action
    var menu: [String: String]? = nil
    var busy = false
  }

  private let table: UITableView
  private let channel: FlutterMethodChannel
  private var snapshot: [String: Any] = [:]
  private var sections: [(String, [Row])] = []
  private var covers: [String: UIImage] = [:]
  private var fetching: Set<String> = []

  init(frame: CGRect, id: Int64, initial: [String: Any], messenger: FlutterBinaryMessenger) {
    table = UITableView(frame: frame, style: .insetGrouped)
    channel = FlutterMethodChannel(name: "cc_comic/discovery/\(id)", binaryMessenger: messenger)
    super.init()
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 56
    table.contentInsetAdjustmentBehavior = .never
    table.backgroundColor = .systemGroupedBackground
    table.cellLayoutMarginsFollowReadableWidth = true
    table.register(CcMineCell.self, forCellReuseIdentifier: "discoveryRow")
    table.dataSource = self
    table.delegate = self
    let refresh = UIRefreshControl()
    refresh.addTarget(self, action: #selector(refreshRows), for: .valueChanged)
    table.refreshControl = refresh
    update(initial)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { result(nil); return }
      switch call.method {
      case "update":
        if let update = call.arguments as? [String: Any] { self.update(update) }
      case "scrollToTop":
        let origin = CGPoint(x: -self.table.adjustedContentInset.left, y: -self.table.adjustedContentInset.top)
        self.table.setContentOffset(origin, animated: call.arguments as? Bool == true)
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }
  func view() -> UIView { table }

  private func update(_ arguments: [String: Any]) {
    guard !(snapshot as NSDictionary).isEqual(to: arguments) else { return }
    snapshot = arguments
    table.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    table.semanticContentAttribute = arguments["rightToLeft"] as? Bool == true ? .forceRightToLeft : .forceLeftToRight
    let bottom = CGFloat((arguments["bottomClearance"] as? NSNumber)?.doubleValue ?? 0)
    table.contentInset.bottom = max(0, bottom)
    table.verticalScrollIndicatorInsets.bottom = max(0, bottom)
    sections = makeSections(arguments)
    let stillVisible = Set(sections.flatMap { $0.1.compactMap { $0.imageToken } })
    covers = covers.filter { stillVisible.contains($0.key) }
    UIView.performWithoutAnimation { table.reloadData() }
  }

  private func makeSections(_ content: [String: Any]) -> [(String, [Row])] {
    var output: [(String, [Row])] = []
    if let resume = content["resume"] as? [String: Any],
       let title = resume["title"] as? String,
       let progress = resume["progress"] as? String {
      let opening = resume["opening"] as? Bool == true
      let failed = resume["failed"] as? Bool == true
      var rows = [
        Row(
          title: title, detail: progress, icon: "book.closed",
          imageToken: resume["image"] as? String, style: .resume,
          menu: opening ? nil : ["kind": "resume"], busy: opening
        ),
      ]
      if failed {
        rows.append(Row(title: "暂时打不开，可再次点按重试", icon: "arrow.clockwise",
          menu: ["kind": "resume"]))
        rows.append(Row(title: "查看漫画详情", icon: "info.circle", menu: ["kind": "resumeDetails"]))
      }
      output.append(("继续阅读", rows))
    }

    let quickRows = (content["shortcuts"] as? [[String: String]] ?? []).compactMap { item -> Row? in
      guard let title = item["title"], let key = item["key"] else { return nil }
      let symbols = ["rank": "chart.bar", "comments": "text.bubble", "latest": "clock", "random": "shuffle"]
      guard let symbol = symbols[key] else { return nil }
      return Row(title: title, icon: symbol, menu: ["kind": "shortcut", "key": key])
    }
    if !quickRows.isEmpty { output.append(("快捷入口", quickRows)) }

    let categoryRows = (content["categories"] as? [[String: Any]] ?? []).compactMap { item -> Row? in
      guard let title = item["title"] as? String, let key = item["key"] as? String else { return nil }
      let enabled = item["enabled"] as? Bool == true
      return Row(
        title: title, detail: enabled ? nil : "网页分类，暂不可打开",
        icon: enabled ? "square.grid.2x2" : "lock",
        imageToken: item["image"] as? String, style: .category,
        menu: enabled ? ["kind": "category", "key": key, "title": title] : nil
      )
    }

    // Keep category controls reachable whether the catalog loaded or not.
    var rows = [Row(title: "编辑分类", icon: "slider.horizontal.3", menu: ["kind": "edit"])]
    if content["loadFailed"] as? Bool == true {
      rows.append(Row(title: categoryRows.isEmpty ? "分类加载失败，点按重试" : "刷新失败，点按重试",
        icon: "arrow.clockwise", menu: ["kind": "retry"]))
    }
    if !categoryRows.isEmpty {
      rows.append(contentsOf: categoryRows)
    } else if content["loadingFirstPage"] as? Bool == true {
      rows.append(Row(title: "正在加载分类…", style: .status, busy: true))
    } else if content["allCategoriesHidden"] as? Bool == true {
      rows.append(Row(title: "没有可显示的分类", detail: "在“编辑分类”中重新选择", style: .status))
    } else if content["loadFailed"] as? Bool != true {
      rows.append(Row(title: "暂无分类", style: .status))
    }
    output.append(("全部分类", rows))
    return output
  }

  @objc private func refreshRows() {
    send(["kind": "refresh"]) { [weak self] _ in
      self?.table.refreshControl?.endRefreshing()
    }
  }

  private func send(_ menu: [String: String], result: FlutterResult? = nil) {
    channel.invokeMethod("action", arguments: menu, result: result)
  }

  func numberOfSections(in tableView: UITableView) -> Int { sections.count }

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    sections[section].1.count
  }

  func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
    sections[section].0
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = tableView.dequeueReusableCell(withIdentifier: "discoveryRow", for: indexPath)
    configure(cell, row: sections[indexPath.section].1[indexPath.row])
    return cell
  }

  private func configure(_ cell: UITableViewCell, row: Row) {
    var content = row.detail == nil ? cell.defaultContentConfiguration() : .subtitleCell()
    content.text = row.title
    content.secondaryText = row.detail
    content.textProperties.numberOfLines = 0
    content.secondaryTextProperties.numberOfLines = 0
    content.textProperties.adjustsFontForContentSizeCategory = true
    content.secondaryTextProperties.adjustsFontForContentSizeCategory = true
    content.secondaryTextProperties.color = .secondaryLabel
    let cover = row.imageToken.flatMap { covers[$0] }
    let placeholder = row.icon.flatMap { UIImage(systemName: $0) }
    content.image = cover?.withRenderingMode(.alwaysOriginal) ?? placeholder
    content.imageProperties.tintColor = row.style == .action ? .secondaryLabel : .tertiaryLabel
    if row.style == .resume || row.style == .category {
      let size = row.style == .resume ? CGSize(width: 48, height: 64) : CGSize(width: 42, height: 42)
      content.imageProperties.maximumSize = size
      content.imageProperties.reservedLayoutSize = size
      content.imageProperties.cornerRadius = 6
      content.imageToTextPadding = 12
    }
    if row.style == .status { content.textProperties.color = .secondaryLabel }
    cell.contentConfiguration = content
    cell.accessoryType = row.menu == nil ? .none : .disclosureIndicator
    if row.busy {
      let indicator = UIActivityIndicatorView(style: .medium)
      cell.accessoryView = indicator
      indicator.startAnimating()
    } else {
      cell.accessoryView = nil
    }
    cell.selectionStyle = row.menu == nil ? .none : .default
    cell.isAccessibilityElement = true
    cell.accessibilityLabel = row.title
    cell.accessibilityValue = [row.detail, row.busy ? "正在载入" : nil].compactMap { $0 }.joined(separator: "，")
    cell.accessibilityHint = row.style == .resume && row.menu != nil ? "继续阅读" : nil
    cell.accessibilityTraits = row.menu == nil ? .staticText : .button
  }

  func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
    guard let token = sections[indexPath.section].1[indexPath.row].imageToken,
          covers[token] == nil, fetching.insert(token).inserted else { return }
    channel.invokeMethod("cover", arguments: token) { [weak self] reply in
      guard let self else { return }
      self.fetching.remove(token)
      guard let bytes = (reply as? FlutterStandardTypedData)?.data,
            bytes.count <= 256 * 1024,
            let image = UIImage(data: bytes, scale: 2) else { return }
      let paths = self.table.indexPathsForVisibleRows ?? []
      for path in paths where self.sections.indices.contains(path.section)
          && self.sections[path.section].1.indices.contains(path.row) {
        let row = self.sections[path.section].1[path.row]
        if row.imageToken == token, let cell = self.table.cellForRow(at: path) {
          self.covers[token] = image
          self.configure(cell, row: row)
        }
      }
    }
  }

  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    if let menu = sections[indexPath.section].1[indexPath.row].menu { send(menu) }
  }
}
