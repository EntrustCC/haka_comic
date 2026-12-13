import Flutter
import UIKit

/// 仅桥接系统控件和用户选择，网络、阅读和账号状态继续由 Flutter 管理。
final class CcNativeUiPlugin: NSObject, FlutterPlugin, UIAdaptivePresentationControllerDelegate {
  static let pluginKey = "CcNativeUiPlugin"
  private var pendingConfirmation: FlutterResult?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "cc_comic/ios_ui", binaryMessenger: registrar.messenger())
    let plugin = CcNativeUiPlugin()
    registrar.addMethodCallDelegate(plugin, channel: channel)
    registrar.register(CcMenuFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_menu")
    registrar.register(CcSliderFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_slider")
    registrar.register(CcGlassButtonFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_glass_button")
    registrar.register(CcHomeBarFactory(messenger: registrar.messenger()), withId: "cc_comic/ios_home_bar")
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "confirm" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard pendingConfirmation == nil else {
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
    alert.addAction(UIAlertAction(title: "取消", style: .cancel) { [weak self] _ in
      self?.finishConfirmation(false)
    })
    let style: UIAlertAction.Style = (args["destructive"] as? Bool == true) ? .destructive : .default
    alert.addAction(UIAlertAction(title: args["confirmLabel"] as? String ?? "确定", style: style) { [weak self] _ in
      self?.finishConfirmation(true)
    })
    presenter.present(alert, animated: true)
    alert.presentationController?.delegate = self
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finishConfirmation(false)
  }

  private func finishConfirmation(_ confirmed: Bool) {
    let result = pendingConfirmation
    pendingConfirmation = nil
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
    if #available(iOS 26.0, *) {
      configuration = .glass()
    } else {
      configuration = .tinted()
    }
    configuration.cornerStyle = .capsule
    configuration.image = UIImage(systemName: imageName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 19, weight: .regular))
    configuration.contentInsets = .zero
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
