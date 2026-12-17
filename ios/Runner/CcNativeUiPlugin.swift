import Flutter
import UIKit

/// 仅桥接系统控件和用户选择，网络、阅读和账号状态继续由 Flutter 管理。
final class CcNativeUiPlugin: NSObject, FlutterPlugin {
  static let pluginKey = "CcNativeUiPlugin"
  private var pendingConfirmation: FlutterResult?
  private var pendingPageJump: FlutterResult?
  private weak var activeAlert: UIAlertController?
  private var alertMonitor: Timer?
  private var alertChoiceTaken = false
  private let readerMenuFeedback = CcReaderMenuFeedbackPresenter()

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "cc_comic/ios_ui", binaryMessenger: registrar.messenger())
    let plugin = CcNativeUiPlugin()
    registrar.addMethodCallDelegate(plugin, channel: channel)
    registrar.register(CcMenuFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_menu")
    registrar.register(CcSliderFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_slider")
    registrar.register(CcGlassButtonFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_glass_button")
    registrar.register(CcHomeBarFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_home_bar")
    registrar.register(CcCredentialsFactory(messenger: registrar.messenger()), withId: "cc_comic/credentials")
    registrar.register(CcReaderMaterialFactory(), withId: "cc_comic/reader_material")
    registrar.register(CcReaderBottomFactory(messenger: registrar.messenger()), withId: "cc_comic/reader_bottom")
    registrar.register(CcAppSettingsFactory(messenger: registrar.messenger()), withId: "cc_comic/app_settings")
    registrar.register(CcSettingsPageFactory(messenger: registrar.messenger()), withId: "cc_comic/settings_page")
    registrar.register(CcRankPageFactory(messenger: registrar.messenger()), withId: "cc_comic/rank")
    registrar.register(CcLocalFavoritesFactory(messenger: registrar.messenger()), withId: "cc_comic/local_favorites")
    registrar.register(CcComicsListFactory(messenger: registrar.messenger()), withId: "cc_comic/comics_list")
    registrar.register(CcDownloadsFactory(messenger: registrar.messenger()), withId: "cc_comic/downloads")
    registrar.register(CcVisibleCategoriesFactory(messenger: registrar.messenger()), withId: "cc_comic/visible_categories")
    registrar.register(CcProfileEditorFactory(messenger: registrar.messenger()), withId: "cc_comic/profile_editor")
    CcReaderSettingsPresenter.register(with: registrar, presenter: Self.topViewController)
    CcReaderChaptersPresenter.register(with: registrar, presenter: Self.topViewController)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "supportsHardwareVolumePaging" {
      #if targetEnvironment(simulator)
        result(false)
      #else
        result(true)
      #endif
      return
    }
    if call.method == "pickPage" {
      showPageJump(call.arguments, result: result)
      return
    }
    if call.method == "showReaderMenuFeedback" {
      guard let args = call.arguments as? [String: Any],
        let owner = args["owner"] as? Int, let locked = args["locked"] as? Bool,
        let readerHost = Self.topViewController() as? FlutterViewController,
        let view = readerHost.viewIfLoaded, view.window != nil
      else {
        result(false)
        return
      }
      readerMenuFeedback.show(locked: locked, owner: owner, in: view)
      result(true)
      return
    }
    if call.method == "hideReaderMenuFeedback" {
      if let owner = call.arguments as? Int { readerMenuFeedback.hide(owner: owner) }
      result(nil)
      return
    }
    guard call.method == "confirm" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard pendingConfirmation == nil, pendingPageJump == nil else {
      result(FlutterError(code: "dialog_busy", message: "已有确认弹窗正在显示", details: nil))
      return
    }
    guard let args = call.arguments as? [String: Any],
      let title = args["title"] as? String,
      let presenter = Self.topViewController(), !(presenter is UIAlertController)
    else {
      result(FlutterError(code: "presenter_unavailable", message: "当前无法显示系统弹窗", details: nil))
      return
    }

    pendingConfirmation = result
    let alert = UIAlertController(title: title, message: args["message"] as? String, preferredStyle: .alert)
    alert.overrideUserInterfaceStyle = (args["dark"] as? Bool == true) ? .dark : .light
    alert.addAction(UIAlertAction(title: "取消", style: .cancel) { [weak self, weak alert] _ in
      self?.finishAfterDismissal(alert, confirmed: false)
    })
    let style: UIAlertAction.Style = (args["destructive"] as? Bool == true) ? .destructive : .default
    alert.addAction(UIAlertAction(title: args["confirmLabel"] as? String ?? "确定", style: style) { [weak self, weak alert] _ in
      self?.finishAfterDismissal(alert, confirmed: true)
    })
    observeAlert(alert)
    presenter.present(alert, animated: true)
  }

  private func showPageJump(_ arguments: Any?, result: @escaping FlutterResult) {
    guard let args = arguments as? [String: Any],
      let current = args["currentPage"] as? Int,
      let pages = args["pages"] as? Int,
      pages > 1, (1...pages).contains(current)
    else {
      result(nil)
      return
    }
    guard pendingPageJump == nil, pendingConfirmation == nil else {
      result(FlutterError(code: "dialog_busy", message: "已有系统弹窗正在显示", details: nil))
      return
    }
    guard let presenter = Self.topViewController(), !(presenter is UIAlertController) else {
      result(FlutterError(code: "presenter_unavailable", message: "当前无法显示系统弹窗", details: nil))
      return
    }

    let range = "当前第 \(current) 页，可输入 1–\(pages)"
    let alert = UIAlertController(title: "跳转到页码", message: range, preferredStyle: .alert)
    let dark = args["dark"] as? Bool == true
    alert.overrideUserInterfaceStyle = dark ? .dark : .light
    pendingPageJump = result

    let jump = UIAlertAction(title: "跳转", style: .default) { [weak self, weak alert] _ in
      guard let self, self.claimAlertChoice(alert) else { return }
      let page = Self.validPage(alert?.textFields?.first?.text, pages: pages)
      self.afterAlertDismissal(alert) { [weak self] in self?.finishPageJump(page) }
    }
    jump.isEnabled = false
    alert.addAction(UIAlertAction(title: "取消", style: .cancel) { [weak self, weak alert] _ in
      guard let self, self.claimAlertChoice(alert) else { return }
      self.afterAlertDismissal(alert) { [weak self] in self?.finishPageJump(nil) }
    })
    alert.addAction(jump)
    alert.preferredAction = jump
    alert.addTextField { [weak self, weak alert] field in
      field.placeholder = "输入页码"
      field.accessibilityLabel = "页码"
      field.accessibilityHint = range
      field.keyboardType = .asciiCapableNumberPad
      field.keyboardAppearance = dark ? .dark : .light
      field.returnKeyType = .go
      field.clearButtonMode = .whileEditing
      field.textAlignment = .center
      field.font = .preferredFont(forTextStyle: .body)
      field.adjustsFontForContentSizeCategory = true
      field.addAction(UIAction { [weak field, weak jump] _ in
        jump?.isEnabled = Self.validPage(field?.text, pages: pages) != nil
      }, for: .editingChanged)
      field.addAction(UIAction { [weak self, weak alert, weak field] _ in
        guard let self, let alert, let page = Self.validPage(field?.text, pages: pages),
          !alert.isBeingDismissed, self.claimAlertChoice(alert) else { return }
        alert.dismiss(animated: true) { [weak self] in self?.finishPageJump(page) }
      }, for: .editingDidEndOnExit)
    }
    observeAlert(alert)
    presenter.present(alert, animated: true) { [weak alert] in
      _ = alert?.textFields?.first?.becomeFirstResponder()
    }
  }

  private static func validPage(_ text: String?, pages: Int) -> Int? {
    guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines),
      !value.isEmpty, value.utf8.allSatisfy({ (48...57).contains($0) }),
      let page = Int(value), (1...pages).contains(page)
    else { return nil }
    return page
  }

  private func finishPageJump(_ page: Int?) {
    let result = pendingPageJump
    pendingPageJump = nil
    stopObservingAlert()
    result?(page)
  }

  private func observeAlert(_ alert: UIAlertController) {
    activeAlert = alert
    alertChoiceTaken = false
    // UIAlertController owns its presentation delegate. Observe an unexpected
    // host/system dismissal here so Flutter never waits on a closed alert.
    alertMonitor = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      guard let self, !self.alertChoiceTaken else { return }
      if let alert = self.activeAlert, alert.isBeingPresented || alert.presentingViewController != nil {
        return
      }
      if self.pendingPageJump != nil {
        self.finishPageJump(nil)
      } else {
        self.finishConfirmation(false)
      }
    }
  }

  private func claimAlertChoice(_ alert: UIAlertController?) -> Bool {
    guard let alert, activeAlert === alert, !alertChoiceTaken else { return false }
    alertChoiceTaken = true
    return true
  }

  private func stopObservingAlert() {
    alertMonitor?.invalidate()
    alertMonitor = nil
    activeAlert = nil
    alertChoiceTaken = false
  }

  deinit { alertMonitor?.invalidate() }

  // 等系统弹窗退出转场完成后再通知 Flutter，避免切换账号时同步销毁原生栏。
  private func finishAfterDismissal(_ alert: UIAlertController?, confirmed: Bool) {
    guard claimAlertChoice(alert) else { return }
    afterAlertDismissal(alert) { [weak self] in self?.finishConfirmation(confirmed) }
  }

  private func afterAlertDismissal(_ alert: UIAlertController?, completion: @escaping () -> Void) {
    DispatchQueue.main.async { [weak alert] in
      if let transition = alert?.transitionCoordinator,
        transition.animate(alongsideTransition: nil, completion: { _ in completion() }) { return }
      completion()
    }
  }

  private func finishConfirmation(_ confirmed: Bool) {
    let result = pendingConfirmation
    pendingConfirmation = nil
    stopObservingAlert()
    result?(confirmed)
  }

  private static func topViewController() -> UIViewController? {
    let root = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive }
      .flatMap { $0.windows }.first(where: { $0.isKeyWindow })?.rootViewController
    var current = root
    while let controller = current {
      if let presented = controller.presentedViewController {
        current = presented
      } else if let nav = controller as? UINavigationController {
        current = nav.visibleViewController
      } else if let tabs = controller as? UITabBarController {
        current = tabs.selectedViewController
      } else {
        return controller
      }
    }
    return current
  }
}

/// 每条阅读工具栏只使用一个原生背景，手势和辅助功能仍由 Flutter 控件处理。
private final class CcReaderMaterialFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcReaderMaterial(frame: frame, arguments: args as? [String: Any] ?? [:])
  }
}

private final class CcReaderMaterial: NSObject, FlutterPlatformView {
  private let background: UIView

  init(frame: CGRect, arguments: [String: Any]) {
    let radius = CGFloat((arguments["radius"] as? NSNumber)?.doubleValue ?? 24)
    if #available(iOS 26.0, *) {
      let glass = UIVisualEffectView(effect: UIGlassEffect())
      glass.cornerConfiguration = .uniformCorners(radius: .fixed(Double(radius)))
      background = glass
    } else {
      let panel = UIView(frame: frame)
      panel.backgroundColor = .secondarySystemGroupedBackground
      panel.layer.cornerCurve = .continuous
      panel.layer.cornerRadius = radius
      panel.layer.borderColor = UIColor.separator.resolvedColor(with: UITraitCollection(
        userInterfaceStyle: arguments["dark"] as? Bool == true ? .dark : .light
      )).cgColor
      panel.layer.borderWidth = 0.5
      background = panel
    }
    super.init()
    background.frame = frame
    background.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    background.isUserInteractionEnabled = false
    background.accessibilityElementsHidden = true
  }

  func view() -> UIView { background }
}

private final class CcMenuFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcMenuView(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcMenuView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let button = UIButton(type: .system)
  private let channel: FlutterMethodChannel

  init(frame: CGRect, viewId: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/ios_menu/\(viewId)", binaryMessenger: messenger)
    super.init()
    container.backgroundColor = .clear
    button.translatesAutoresizingMaskIntoConstraints = false
    button.showsMenuAsPrimaryAction = true
    container.addSubview(button)
    NSLayoutConstraint.activate([
      button.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      button.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      button.topAnchor.constraint(equalTo: container.topAnchor),
      button.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    update(arguments as? [String: Any] ?? [:])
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

  private func update(_ args: [String: Any]) {
    container.overrideUserInterfaceStyle = (args["dark"] as? Bool == true) ? .dark : .light
    button.accessibilityLabel = args["tooltip"] as? String
    button.accessibilityValue = args["accessibilityValue"] as? String
    button.accessibilityIdentifier = args["tooltip"] as? String
    let imageName = args["systemImage"] as? String ?? "ellipsis"
    var configuration: UIButton.Configuration
    let settingsRow = args["settingsRow"] as? Bool == true
    button.contentHorizontalAlignment = settingsRow ? .trailing : .center
    if settingsRow {
      configuration = .plain()
      configuration.imagePlacement = .trailing
      configuration.baseForegroundColor = .secondaryLabel
    } else if #available(iOS 26.0, *) {
      configuration = .glass()
    } else {
      configuration = .tinted()
    }
    configuration.cornerStyle = .capsule
    configuration.image = UIImage(systemName: imageName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .regular))
    configuration.contentInsets = settingsRow
      ? NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 16)
      : .zero
    button.configuration = configuration
    if let argb = args["tint"] as? NSNumber {
      let value = argb.uint32Value
      button.tintColor = UIColor(red: CGFloat((value >> 16) & 255) / 255,
        green: CGFloat((value >> 8) & 255) / 255, blue: CGFloat(value & 255) / 255,
        alpha: CGFloat((value >> 24) & 255) / 255)
    }
    let entries = args["items"] as? [[String: Any]] ?? []
    button.menu = UIMenu(children: entries.compactMap { item in
      guard let id = item["id"] as? String, let title = item["title"] as? String else { return nil }
      var attributes: UIMenuElement.Attributes = []
      if item["destructive"] as? Bool == true { attributes.insert(.destructive) }
      if item["enabled"] as? Bool == false { attributes.insert(.disabled) }
      let image = (item["systemImage"] as? String).flatMap { UIImage(systemName: $0) }
      return UIAction(title: title, image: image, attributes: attributes,
        state: item["selected"] as? Bool == true ? .on : .off) { [weak self] _ in
          self?.channel.invokeMethod("selected", arguments: id)
      }
    })
  }
}
