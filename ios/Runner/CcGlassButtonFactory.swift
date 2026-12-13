import Flutter
import UIKit

final class CcGlassButtonFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcGlassButtonView(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcGlassButtonView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let button = UIButton(type: .system)
  private let channel: FlutterMethodChannel

  init(frame: CGRect, viewId: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/ios_glass_button/\(viewId)", binaryMessenger: messenger)
    super.init()
    container.backgroundColor = .clear
    button.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(button)
    NSLayoutConstraint.activate([
      button.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      button.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      button.topAnchor.constraint(equalTo: container.topAnchor),
      button.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    button.addAction(UIAction { [weak self] _ in
      self?.channel.invokeMethod("pressed", arguments: nil)
    }, for: .primaryActionTriggered)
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
    container.overrideUserInterfaceStyle = args["dark"] as? Bool == true ? .dark : .light
    // 交互、减少透明度与动态效果交给系统玻璃按钮处理。
    let prominent = args["prominent"] as? Bool == true
    var configuration: UIButton.Configuration
    if #available(iOS 26.0, *) {
      configuration = prominent ? .prominentGlass() : .glass()
    } else {
      configuration = prominent ? .filled() : .tinted()
    }
    configuration.cornerStyle = .capsule
    configuration.title = args["iconOnly"] as? Bool == true ? nil : args["label"] as? String
    configuration.image = (args["systemImage"] as? String).flatMap { UIImage(systemName: $0) }
    configuration.imagePadding = 6
    configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
    let fontSize = CGFloat((args["fontSize"] as? NSNumber)?.doubleValue ?? 15)
    let font = UIFont.systemFont(ofSize: fontSize, weight: .medium)
    configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
      var attributes = attributes
      attributes.font = font
      return attributes
    }
    configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(font: font)
    if let argb = args["tint"] as? NSNumber {
      let value = argb.uint32Value
      button.tintColor = UIColor(red: CGFloat((value >> 16) & 255) / 255,
        green: CGFloat((value >> 8) & 255) / 255, blue: CGFloat(value & 255) / 255,
        alpha: CGFloat((value >> 24) & 255) / 255)
    }
    button.configuration = configuration
    button.isEnabled = args["enabled"] as? Bool ?? true
    button.accessibilityLabel = args["accessibilityLabel"] as? String ?? configuration.title
    var traits: UIAccessibilityTraits = .button
    if args["selected"] as? Bool == true { traits.insert(.selected) }
    if !button.isEnabled { traits.insert(.notEnabled) }
    button.accessibilityTraits = traits
  }
}
