import Flutter
import UIKit

/// Stable chapter indices cross the bridge; UIKit never owns reading state.
struct CcReaderChapterDirectory {
  struct Entry {
    let index: Int
    let order: Int
    let title: String

    init?(_ data: [String: Any]) {
      guard let index = (data["index"] as? NSNumber)?.intValue, index >= 0,
        let order = (data["order"] as? NSNumber)?.intValue,
        let title = data["title"] as? String else { return nil }
      self.index = index
      self.order = order
      self.title = title
    }

    var displayTitle: String {
      title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "第 \(order) 章" : title
    }
  }

  let entries: [Entry]

  func rows(matching query: String, newestFirst: Bool) -> [Entry] {
    let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let order = Int(text.folding(options: .widthInsensitive, locale: .current))
    return entries.filter {
      text.isEmpty || $0.displayTitle.localizedStandardContains(text) || order == $0.order
    }.sorted {
      if $0.order == $1.order { return $0.index < $1.index }
      return newestFirst ? $0.order > $1.order : $0.order < $1.order
    }
  }
}

final class CcReaderChaptersPresenter: NSObject, UIAdaptivePresentationControllerDelegate {
  private let presenter: () -> UIViewController?
  private var pending: FlutterResult?
  private var closing = false

  private init(presenter: @escaping () -> UIViewController?) {
    self.presenter = presenter
  }

  static func register(
    with registrar: FlutterPluginRegistrar,
    presenter: @escaping () -> UIViewController?
  ) {
    let owner = CcReaderChaptersPresenter(presenter: presenter)
    let channel = FlutterMethodChannel(name: "cc_comic/reader_chapters", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in owner.handle(call, result: result) }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "present" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard pending == nil, let host = presenter(), !(host is UIAlertController),
      host.viewIfLoaded?.window != nil, host.presentedViewController == nil,
      !host.isBeingDismissed, !host.isBeingPresented
    else {
      result(FlutterError(code: "presenter_unavailable", message: "无法打开章节目录", details: nil))
      return
    }
    guard let arguments = call.arguments as? [String: Any],
      let rawEntries = arguments["entries"] as? [[String: Any]]
    else {
      result(FlutterError(code: "invalid_chapters", message: "无效的章节目录", details: nil))
      return
    }
    let entries = rawEntries.compactMap(CcReaderChapterDirectory.Entry.init)
    guard entries.count == rawEntries.count,
      Set(entries.map(\.index)).count == entries.count,
      entries.allSatisfy({ $0.index < entries.count })
    else {
      result(FlutterError(code: "invalid_chapters", message: "无效的章节目录", details: nil))
      return
    }
    let model = CcReaderChapterDirectory(entries: entries)
    let animated = arguments["disableAnimations"] as? Bool != true && !UIAccessibility.isReduceMotionEnabled
    let controller = CcReaderChapterTable(
      directory: model,
      current: (arguments["currentIndex"] as? NSNumber)?.intValue,
      newestFirst: arguments["newestFirst"] as? Bool == true,
      onClose: { [weak self, weak host] index in
        guard let self, !self.closing else { return }
        self.closing = true
        guard let host else { self.finish(index); return }
        host.dismiss(animated: animated) { [weak self] in self?.finish(index) }
      }
    )
    let navigation = UINavigationController(rootViewController: controller)
    navigation.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    navigation.modalPresentationStyle = .pageSheet
    navigation.sheetPresentationController?.detents = [.large()]
    navigation.sheetPresentationController?.prefersGrabberVisible = true
    navigation.presentationController?.delegate = self
    pending = result
    host.present(navigation, animated: animated)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finish(nil)
  }

  private func finish(_ index: Int?) {
    guard let reply = pending else { return }
    pending = nil
    closing = false
    if let index { reply(index) } else { reply(nil) }
  }
}

private final class CcReaderChapterTable: UITableViewController, UISearchResultsUpdating {
  private let directory: CcReaderChapterDirectory
  private let current: Int?
  private var newestFirst: Bool
  private let onClose: (Int?) -> Void
  private let search = UISearchController(searchResultsController: nil)
  private var filtered: [CcReaderChapterDirectory.Entry] = []
  private var didLocate = false

  init(
    directory: CcReaderChapterDirectory, current: Int?, newestFirst: Bool,
    onClose: @escaping (Int?) -> Void
  ) {
    self.directory = directory
    self.current = current
    self.newestFirst = newestFirst
    self.onClose = onClose
    super.init(style: .insetGrouped)
  }

  required init?(coder: NSCoder) { nil }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "目录"
    navigationItem.largeTitleDisplayMode = .never
    navigationItem.rightBarButtonItem = UIBarButtonItem(
      title: "完成", style: .done, target: self, action: #selector(done)
    )
    navigationItem.rightBarButtonItem?.accessibilityIdentifier = "reader.chapters.done"
    let sort = UIBarButtonItem(image: UIImage(systemName: "arrow.up.arrow.down"), menu: nil)
    sort.accessibilityLabel = "章节排序"
    sort.accessibilityIdentifier = "reader.chapters.sort"
    navigationItem.leftBarButtonItem = sort
    updateSortMenu()

    definesPresentationContext = true
    search.searchResultsUpdater = self
    search.obscuresBackgroundDuringPresentation = false
    search.hidesNavigationBarDuringPresentation = false
    search.searchBar.placeholder = "搜索章节名或序号"
    search.searchBar.accessibilityIdentifier = "reader.chapters.query"
    navigationItem.searchController = search
    navigationItem.hidesSearchBarWhenScrolling = false

    tableView.backgroundColor = .systemGroupedBackground
    tableView.rowHeight = UITableView.automaticDimension
    tableView.estimatedRowHeight = 50
    tableView.keyboardDismissMode = .onDrag
    tableView.register(UITableViewCell.self, forCellReuseIdentifier: "chapter")
    refresh()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    if !didLocate, tableView.bounds.height > 0 {
      didLocate = true
      locateCurrent()
    }
  }

  @objc private func done() { onClose(nil) }

  private func updateSortMenu() {
    navigationItem.leftBarButtonItem?.menu = UIMenu(children: [
      UIAction(title: "正序", state: newestFirst ? .off : .on) { [weak self] _ in
        self?.setSort(newest: false)
      },
      UIAction(title: "倒序", state: newestFirst ? .on : .off) { [weak self] _ in
        self?.setSort(newest: true)
      },
    ])
  }

  private func setSort(newest: Bool) {
    guard newest != newestFirst else { return }
    newestFirst = newest
    updateSortMenu()
    refresh()
    tableView.layoutIfNeeded()
    locateCurrent()
  }

  private var query: String {
    (search.searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  }

  func updateSearchResults(for searchController: UISearchController) {
    refresh()
    scrollToStart()
  }

  private func refresh() {
    filtered = directory.rows(matching: query, newestFirst: newestFirst)
    if filtered.isEmpty {
      var empty = UIContentUnavailableConfiguration.empty()
      empty.text = query.isEmpty ? "暂无可读章节" : "没有找到对应章节"
      if !query.isEmpty { empty.secondaryText = "试试章节名或序号" }
      contentUnavailableConfiguration = empty
    } else {
      contentUnavailableConfiguration = nil
    }
    tableView.reloadData()
  }

  private func locateCurrent() {
    guard let current, let index = filtered.firstIndex(where: { $0.index == current }) else {
      scrollToStart()
      return
    }
    tableView.scrollToRow(at: IndexPath(row: index, section: 0), at: .middle, animated: false)
  }

  private func scrollToStart() {
    tableView.setContentOffset(CGPoint(x: 0, y: -tableView.adjustedContentInset.top), animated: false)
  }

  override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
    filtered.count
  }

  override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
    query.isEmpty ? "共 \(directory.entries.count) 章" : "找到 \(filtered.count) 章"
  }

  override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let row = filtered[indexPath.row]
    let selected = row.index == current
    let cell = tableView.dequeueReusableCell(withIdentifier: "chapter", for: indexPath)
    var content = cell.defaultContentConfiguration()
    content.text = row.displayTitle
    content.textProperties.font = .preferredFont(forTextStyle: .body)
    content.textProperties.numberOfLines = 0
    content.secondaryText = selected ? "正在阅读" : nil
    cell.contentConfiguration = content
    cell.accessoryType = selected ? .checkmark : .none
    cell.accessibilityLabel = row.displayTitle
    cell.accessibilityValue = selected ? "正在阅读" : nil
    if selected { cell.accessibilityTraits.insert(.selected) }
    else { cell.accessibilityTraits.remove(.selected) }
    cell.accessibilityIdentifier = "reader.chapters.row.\(row.index)"
    return cell
  }

  override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: false)
    onClose(filtered[indexPath.row].index)
  }
}
