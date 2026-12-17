import Flutter
import UIKit

final class CcAppSettingsFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcAppSettingsView(frame: frame, id: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcAppSettingsView: NSObject, FlutterPlatformView, UITableViewDataSource, UITableViewDelegate {
  private let container: UIView
  private let table = UITableView(frame: .zero, style: .insetGrouped)
  private let channel: FlutterMethodChannel
  private var sections: [(title: String, rows: [[String: Any]])] = []
  private var lastSnapshot: NSDictionary?

  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/app_settings/\(id)", binaryMessenger: messenger)
    super.init()

    let bar = UINavigationBar()
    let item = UINavigationItem()
    let back = UIAction(title: "", image: UIImage(systemName: "chevron.backward")) { [weak self] _ in
      self?.notify("back")
    }
    item.leftBarButtonItem = UIBarButtonItem(primaryAction: back)
    item.leftBarButtonItem?.accessibilityLabel = "返回"
    item.leftBarButtonItem?.title = nil
    bar.items = [item]
    bar.translatesAutoresizingMaskIntoConstraints = false
    table.translatesAutoresizingMaskIntoConstraints = false
    container.backgroundColor = .systemGroupedBackground
    table.backgroundColor = .systemGroupedBackground
    table.contentInsetAdjustmentBehavior = .never
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 50
    table.dataSource = self
    table.delegate = self
    container.addSubview(table)
    container.addSubview(bar)
    NSLayoutConstraint.activate([
      bar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      bar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      bar.topAnchor.constraint(equalTo: container.topAnchor),
      bar.heightAnchor.constraint(equalToConstant: 44),
      table.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      table.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      table.topAnchor.constraint(equalTo: bar.bottomAnchor),
      table.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    update(arguments as? [String: Any] ?? [:])
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let snapshot = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.update(snapshot)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { container }

  private func update(_ snapshot: [String: Any]) {
    let next = snapshot as NSDictionary
    if lastSnapshot == next { return }
    lastSnapshot = next
    container.overrideUserInterfaceStyle = snapshot["dark"] as? Bool == true ? .dark : .light
    sections = (snapshot["sections"] as? [[String: Any]] ?? []).compactMap { section in
      guard let rows = section["rows"] as? [[String: Any]], !rows.isEmpty else { return nil }
      return (section["title"] as? String ?? "", rows)
    }
    table.reloadData()
  }

  private func notify(_ id: String, value: Any? = nil) {
    var data: [String: Any] = ["id": id]
    if let value { data["value"] = value }
    channel.invokeMethod("selected", arguments: data)
  }

  func numberOfSections(in tableView: UITableView) -> Int { sections.count }

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    sections[section].rows.count
  }

  func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
    let title = sections[section].title
    guard !title.isEmpty else { return nil }
    let view = UIView()
    view.directionalLayoutMargins = NSDirectionalEdgeInsets(
      top: section == 0 ? 2 : 14, leading: 16, bottom: 7, trailing: 16
    )
    let label = UILabel()
    label.translatesAutoresizingMaskIntoConstraints = false
    label.font = .preferredFont(forTextStyle: section == 0 ? .largeTitle : .footnote)
    label.adjustsFontForContentSizeCategory = true
    label.accessibilityTraits.insert(.header)
    label.textColor = section == 0 ? .label : .secondaryLabel
    label.numberOfLines = 0
    // One row of actual widget chrome, then the title at the grouped list inset.
    label.text = section == 0 ? "设置\n\(title)" : title
    if section == 0 {
      let text = NSMutableAttributedString(string: "设置", attributes: [
        .font: UIFont.preferredFont(forTextStyle: .largeTitle),
        .foregroundColor: UIColor.label,
      ])
      text.append(NSAttributedString(string: "\n\(title)", attributes: [
        .font: UIFont.preferredFont(forTextStyle: .footnote),
        .foregroundColor: UIColor.secondaryLabel,
      ]))
      label.attributedText = text
    }
    view.addSubview(label)
    let guide = view.layoutMarginsGuide
    NSLayoutConstraint.activate([
      label.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
      label.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
      label.topAnchor.constraint(equalTo: guide.topAnchor),
      label.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
    ])
    return view
  }

  func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
    sections[section].title.isEmpty ? 12 : UITableView.automaticDimension
  }

  func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
    let row = sections[indexPath.section].rows[indexPath.row]
    let kind = row["kind"] as? String
    guard row["enabled"] as? Bool != false,
      kind == "route" || kind == "action" || kind == "destructive"
    else { return nil }
    return indexPath
  }

  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    if let id = sections[indexPath.section].rows[indexPath.row]["id"] as? String {
      notify(id)
    }
  }

  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
    let row = sections[indexPath.section].rows[indexPath.row]
    guard let id = row["id"] as? String, let title = row["title"] as? String else { return cell }
    let kind = row["kind"] as? String ?? "route"
    let value = row["value"] as? String
    let enabled = row["enabled"] as? Bool != false
    let color: UIColor = !enabled ? .tertiaryLabel : kind == "destructive" ? .systemRed : .label

    if kind == "slider" {
      configureSlider(cell, id: id, title: title, value: value, number: row["number"] as? NSNumber)
      return cell
    }

    let largeText = tableView.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    var content = (kind == "toggle" || largeText)
      ? UIListContentConfiguration.subtitleCell()
      : UIListContentConfiguration.valueCell()
    content.text = title
    content.textProperties.color = color
    content.textProperties.numberOfLines = 0
    content.secondaryText = (row["detail"] as? String) ?? value
    content.secondaryTextProperties.color = .secondaryLabel
    content.secondaryTextProperties.numberOfLines = 0
    content.image = (row["icon"] as? String).flatMap { UIImage(systemName: $0) }
    content.imageProperties.tintColor = kind == "destructive" ? .systemRed : Self.tint(row["tint"] as? String)
    content.imageProperties.preferredSymbolConfiguration = .init(pointSize: 18, weight: .medium)
    content.imageProperties.reservedLayoutSize = CGSize(width: 22, height: 22)
    cell.contentConfiguration = content

    if kind == "route" {
      cell.accessoryType = .disclosureIndicator
    } else if kind == "toggle" {
      let control = UISwitch()
      control.isOn = row["checked"] as? Bool ?? false
      control.accessibilityLabel = title
      control.accessibilityHint = row["detail"] as? String
      control.addAction(UIAction { [weak self, weak control] _ in
        if let control { self?.notify(id, value: control.isOn) }
      }, for: .valueChanged)
      cell.accessoryView = control
      cell.isAccessibilityElement = false
      cell.contentView.accessibilityElementsHidden = true
      cell.selectionStyle = .none
    } else if kind == "choice" {
      configureChoice(cell, id: id, title: title, value: value, row: row)
    } else if !enabled {
      cell.selectionStyle = .none
      cell.accessibilityTraits.insert(.notEnabled)
    }
    return cell
  }

  private func configureChoice(_ cell: UITableViewCell, id: String, title: String, value: String?, row: [String: Any]) {
    let labels = row["options"] as? [String] ?? []
    let selected = row["selected"] as? Int
    let button = UIButton(type: .system)
    button.translatesAutoresizingMaskIntoConstraints = false
    button.showsMenuAsPrimaryAction = true
    button.isAccessibilityElement = true
    button.accessibilityLabel = title
    button.accessibilityValue = value
    button.accessibilityHint = "显示可选项"
    button.menu = UIMenu(title: title, options: .singleSelection, children: labels.enumerated().map { index, label in
      UIAction(title: label, state: index == selected ? .on : .off) { [weak self] _ in
        self?.notify(id, value: index)
      }
    })
    cell.isAccessibilityElement = false
    cell.contentView.accessibilityElementsHidden = true
    cell.selectionStyle = .none
    // The visible UILabels keep Dynamic Type, the whole row opens the system menu.
    cell.addSubview(button)
    NSLayoutConstraint.activate([
      button.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
      button.trailingAnchor.constraint(equalTo: cell.trailingAnchor),
      button.topAnchor.constraint(equalTo: cell.topAnchor),
      button.bottomAnchor.constraint(equalTo: cell.bottomAnchor),
    ])
  }

  private func configureSlider(_ cell: UITableViewCell, id: String, title: String, value: String?, number: NSNumber?) {
    let label = UILabel()
    label.text = value.map { "\(title) · \($0)" } ?? title
    label.font = .preferredFont(forTextStyle: .body)
    label.adjustsFontForContentSizeCategory = true
    label.numberOfLines = 0
    label.isAccessibilityElement = false
    let slider = UISlider()
    slider.minimumValue = 0.5
    slider.maximumValue = 2
    slider.value = number?.floatValue ?? 1
    slider.isContinuous = false
    slider.accessibilityLabel = title
    slider.accessibilityValue = value
    slider.addAction(UIAction { [weak self, weak slider] _ in
      if let slider { self?.notify(id, value: Double(slider.value)) }
    }, for: .valueChanged)
    let stack = UIStackView(arrangedSubviews: [label, slider])
    stack.axis = .vertical
    stack.spacing = 4
    stack.translatesAutoresizingMaskIntoConstraints = false
    cell.contentView.addSubview(stack)
    let guide = cell.contentView.layoutMarginsGuide
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
      stack.topAnchor.constraint(equalTo: guide.topAnchor),
      stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
      slider.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
    ])
    cell.selectionStyle = .none
    cell.isAccessibilityElement = false
  }

  private static func tint(_ key: String?) -> UIColor {
    switch key {
    case "blue": return .systemBlue
    case "purple": return .systemPurple
    case "orange": return .systemOrange
    case "teal": return .systemTeal
    case "green": return .systemGreen
    default: return .secondaryLabel
    }
  }
}

final class CcVisibleCategoriesFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcVisibleCategoriesView(frame: frame, id: id, arguments: args, messenger: messenger)
  }
}

/// UIKit owns selection visuals and accessibility. Flutter owns preference
/// writes and the existing empty-list-means-all contract.
private final class CcVisibleCategoriesView: NSObject, FlutterPlatformView, UITableViewDataSource, UITableViewDelegate {
  private let container: UIView
  private let table = UITableView(frame: .zero, style: .insetGrouped)
  private let allButton: UIBarButtonItem
  private let channel: FlutterMethodChannel
  private var names: [String] = []
  private var selected: Set<String> = []
  private var summary = ""

  init(frame: CGRect, id: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/visible_categories/\(id)", binaryMessenger: messenger)
    allButton = UIBarButtonItem(title: "全选", style: .plain, target: nil, action: nil)
    super.init()

    let bar = UINavigationBar()
    let item = UINavigationItem(title: "编辑分类")
    let back = UIBarButtonItem(image: UIImage(systemName: "chevron.backward"), style: .plain,
      target: self, action: #selector(goBack))
    back.accessibilityLabel = "返回"
    allButton.target = self
    allButton.action = #selector(selectAll)
    item.leftBarButtonItem = back
    item.rightBarButtonItem = allButton
    bar.items = [item]

    container.backgroundColor = .systemGroupedBackground
    table.backgroundColor = .systemGroupedBackground
    table.contentInsetAdjustmentBehavior = .never
    table.rowHeight = UITableView.automaticDimension
    table.estimatedRowHeight = 48
    table.sectionHeaderHeight = UITableView.automaticDimension
    table.estimatedSectionHeaderHeight = 55
    table.dataSource = self
    table.delegate = self
    table.register(UITableViewCell.self, forCellReuseIdentifier: "category")
    table.register(CcCategoryHeader.self, forHeaderFooterViewReuseIdentifier: "categoryHeader")

    bar.translatesAutoresizingMaskIntoConstraints = false
    table.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(table)
    container.addSubview(bar)
    NSLayoutConstraint.activate([
      bar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      bar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      bar.topAnchor.constraint(equalTo: container.topAnchor),
      bar.heightAnchor.constraint(equalToConstant: 44),
      table.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      table.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      table.topAnchor.constraint(equalTo: bar.bottomAnchor),
      table.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])

    update(arguments as? [String: Any] ?? [:])
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let payload = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.update(payload)
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { container }

  private func update(_ data: [String: Any]) {
    let newNames = data["categories"] as? [String] ?? []
    let newSelected = Set(data["selected"] as? [String] ?? [])
    let all = data["all"] as? Bool == true
    let baseSummary = data["summary"] as? String ?? ""
    let newSummary = all ? "\(baseSummary) · \(newNames.count) 项" : baseSummary
    container.overrideUserInterfaceStyle = data["dark"] as? Bool == true ? .dark : .light
    if let argb = (data["tint"] as? NSNumber)?.uint32Value {
      container.tintColor = UIColor(
        red: CGFloat((argb >> 16) & 255) / 255,
        green: CGFloat((argb >> 8) & 255) / 255,
        blue: CGFloat(argb & 255) / 255,
        alpha: CGFloat((argb >> 24) & 255) / 255
      )
    }
    allButton.isEnabled = !all
    let changed = selected.symmetricDifference(newSelected)
    let needsReload = names != newNames
    let summaryChanged = summary != newSummary
    names = newNames
    selected = newSelected
    summary = newSummary
    if needsReload {
      table.reloadData()
    } else {
      for path in table.indexPathsForVisibleRows ?? [] where changed.contains(names[path.row]) {
        if let cell = table.cellForRow(at: path) { configure(cell, name: names[path.row]) }
      }
      if summaryChanged, let header = table.headerView(forSection: 0) as? CcCategoryHeader {
        header.summary.text = summary
        table.beginUpdates()
        table.endUpdates()
      }
    }
  }

  private func notify(_ action: String, name: String? = nil) {
    var data: [String: Any] = ["action": action]
    if let name { data["name"] = name }
    channel.invokeMethod("selected", arguments: data)
  }

  @objc private func goBack() { notify("back") }

  @objc private func selectAll() { notify("all") }

  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    names.count
  }

  func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
    let header = tableView.dequeueReusableHeaderFooterView(withIdentifier: "categoryHeader") as? CcCategoryHeader
    header?.summary.text = summary
    return header
  }

  func tableView(_ tableView: UITableView, cellForRowAt path: IndexPath) -> UITableViewCell {
    let cell = tableView.dequeueReusableCell(withIdentifier: "category", for: path)
    configure(cell, name: names[path.row])
    return cell
  }

  func tableView(_ tableView: UITableView, didSelectRowAt path: IndexPath) {
    tableView.deselectRow(at: path, animated: true)
    guard names.indices.contains(path.row) else { return }
    notify("toggle", name: names[path.row])
  }

  private func configure(_ cell: UITableViewCell, name: String) {
    var content = UIListContentConfiguration.cell()
    content.text = name
    content.textProperties.numberOfLines = 0
    cell.contentConfiguration = content
    let checked = selected.contains(name)
    cell.accessoryType = checked ? .checkmark : .none
    cell.isAccessibilityElement = true
    cell.accessibilityLabel = name
    cell.accessibilityTraits = checked ? [.button, .selected] : [.button]
  }
}

private final class CcCategoryHeader: UITableViewHeaderFooterView {
  let summary = UILabel()

  override init(reuseIdentifier: String?) {
    super.init(reuseIdentifier: reuseIdentifier)
    let title = UILabel()
    title.text = "选择要显示的分类"
    title.font = .preferredFont(forTextStyle: .headline)
    title.textColor = .label
    title.accessibilityTraits.insert(.header)
    summary.font = .preferredFont(forTextStyle: .footnote)
    summary.textColor = .secondaryLabel
    for label in [title, summary] {
      label.numberOfLines = 0
      label.adjustsFontForContentSizeCategory = true
    }
    let stack = UIStackView(arrangedSubviews: [title, summary])
    stack.axis = .vertical
    stack.spacing = 6
    stack.translatesAutoresizingMaskIntoConstraints = false
    contentView.addSubview(stack)
    let guide = contentView.layoutMarginsGuide
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
      stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
      stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
    ])
  }

  required init?(coder: NSCoder) { nil }
}
