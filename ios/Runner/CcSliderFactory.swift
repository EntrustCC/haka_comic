import Flutter
import UIKit

/// 滑块仅交换数值，设置的持久化和阅读状态仍归 Flutter 所有。
final class CcSliderFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcSliderView(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcSliderView: NSObject, FlutterPlatformView {
  private let slider: UISlider
  private let channel: FlutterMethodChannel
  private var divisions: Int?
  private var minimum: Float = 0
  private var maximum: Float = 1
  private var lastSentValue: Float?

  init(frame: CGRect, viewId: Int64, arguments: Any?, messenger: FlutterBinaryMessenger) {
    slider = UISlider(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/ios_slider/\(viewId)", binaryMessenger: messenger)
    super.init()
    slider.isContinuous = true
    slider.addTarget(self, action: #selector(valueChanged), for: .valueChanged)
    slider.addTarget(self, action: #selector(editingEnded), for: [.touchUpInside, .touchUpOutside, .touchCancel])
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

  func view() -> UIView { slider }

  private func update(_ args: [String: Any]) {
    let minimum = (args["min"] as? NSNumber)?.floatValue ?? 0
    let maximum = (args["max"] as? NSNumber)?.floatValue ?? 1
    guard minimum.isFinite, maximum.isFinite, maximum > minimum else { return }
    let newDivisions = (args["divisions"] as? NSNumber)?.intValue
    if minimum != self.minimum || maximum != self.maximum || newDivisions != divisions {
      self.minimum = minimum
      self.maximum = maximum
      divisions = newDivisions
      // 系统轨道使用 0…1 的归一化位置，业务范围仅在桥接边界转换。
      // 使用 iOS 26 的离散刻度，系统同时处理吸附和 VoiceOver 步进。
      if #available(iOS 26.0, *) {
        slider.trackConfiguration = newDivisions.flatMap { count in
          guard count > 0 else { return nil }
          return UISlider.TrackConfiguration(numberOfTicks: count + 1)
        }
      }
    }
    slider.overrideUserInterfaceStyle = (args["dark"] as? Bool == true) ? .dark : .light
    slider.isEnabled = args["enabled"] as? Bool ?? true
    slider.accessibilityLabel = args["label"] as? String
    slider.accessibilityValue = args["valueLabel"] as? String
    if let argb = args["tint"] as? NSNumber {
      let value = argb.uint32Value
      slider.tintColor = UIColor(red: CGFloat((value >> 16) & 255) / 255,
        green: CGFloat((value >> 8) & 255) / 255, blue: CGFloat(value & 255) / 255,
        alpha: CGFloat((value >> 24) & 255) / 255)
    }
    // Flutter 回传的上一帧数值不能把正在拖动的系统滑块拉回旧位置。
    if !slider.isTracking, let value = (args["value"] as? NSNumber)?.floatValue, value.isFinite {
      slider.value = (value - minimum) / (maximum - minimum)
      lastSentValue = nil
    }
  }

  @objc private func valueChanged() {
    var fraction = slider.value
    if let divisions, divisions > 0 {
      fraction = (fraction * Float(divisions)).rounded() / Float(divisions)
    }
    let value = minimum + min(1, max(0, fraction)) * (maximum - minimum)
    guard value != lastSentValue else { return }
    lastSentValue = value
    channel.invokeMethod("changed", arguments: Double(value))
  }

  @objc private func editingEnded() {
    if let divisions, divisions > 0 {
      slider.value = (slider.value * Float(divisions)).rounded() / Float(divisions)
    }
    valueChanged()
  }
}
