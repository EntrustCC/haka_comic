import Flutter
import UIKit

final class CcReaderBottomFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcReaderBottomView(frame: frame, id: viewId, initial: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

private final class ReaderProgressSlider: UISlider {
  override func accessibilityIncrement() {
    value = min(maximumValue, value.rounded() + 1)
    sendActions(for: .valueChanged)
  }

  override func accessibilityDecrement() {
    value = max(minimumValue, value.rounded() - 1)
    sendActions(for: .valueChanged)
  }
}

private final class CcReaderBottomView: NSObject, FlutterPlatformView {
  private let root: UIView
  private let material = UIVisualEffectView()
  private let body = UIStackView()
  private let navigationRow = UIStackView()
  private let sliderRow = UIStackView()
  private let toolsRow = UIStackView()
  private let slider = ReaderProgressSlider()
  private let page = UIButton(type: .system)
  private let previous = UIButton(type: .system)
  private let next = UIButton(type: .system)
  private let chapters = UIButton(type: .system)
  private let settings = UIButton(type: .system)
  private let tools = UIButton(type: .system)
  private let channel: FlutterMethodChannel
  private var last: [String: Any] = [:]
  private var dragged = false
  private var lastPreview: Int?
  private var lastCommit: Int?

  init(frame: CGRect, id: Int64, initial: [String: Any], messenger: FlutterBinaryMessenger) {
    root = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/reader_bottom/\(id)", binaryMessenger: messenger)
    super.init()

    material.isUserInteractionEnabled = false
    material.accessibilityElementsHidden = true
    material.translatesAutoresizingMaskIntoConstraints = false
    root.addSubview(material)

    body.axis = .vertical
    body.spacing = 1
    body.translatesAutoresizingMaskIntoConstraints = false
    root.addSubview(body)
    for row in [navigationRow, sliderRow, toolsRow] {
      row.axis = .horizontal
      row.alignment = .fill
      row.spacing = 2
      body.addArrangedSubview(row)
    }
    navigationRow.heightAnchor.constraint(equalToConstant: 44).isActive = true
    let scrubberHeight = sliderRow.heightAnchor.constraint(equalToConstant: 44)
    scrubberHeight.priority = .defaultHigh // UIStackView collapses its hidden row to zero.
    scrubberHeight.isActive = true
    toolsRow.distribution = .fillEqually
    toolsRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    NSLayoutConstraint.activate([
      material.leadingAnchor.constraint(equalTo: root.leadingAnchor),
      material.trailingAnchor.constraint(equalTo: root.trailingAnchor),
      material.topAnchor.constraint(equalTo: root.topAnchor),
      material.bottomAnchor.constraint(equalTo: root.bottomAnchor),
      body.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 8),
      body.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -8),
      body.topAnchor.constraint(equalTo: root.topAnchor, constant: 6),
      body.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -6),
    ])

    configure(previous, title: nil, symbol: "backward.end", accessibilityLabel: "上一章", action: "previous")
    configure(next, title: nil, symbol: "forward.end", accessibilityLabel: "下一章", action: "next")
    previous.widthAnchor.constraint(equalToConstant: 44).isActive = true
    next.widthAnchor.constraint(equalToConstant: 44).isActive = true
    configure(page, title: "", symbol: nil, accessibilityLabel: "跳转到指定页", action: "page")
    page.widthAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
    configure(chapters, title: "目录", symbol: "list.bullet", accessibilityLabel: "目录", action: "chapters")
    configure(settings, title: "设置", symbol: "slider.horizontal.3", accessibilityLabel: "阅读设置", action: "settings")
    configure(tools, title: "更多", symbol: "ellipsis", accessibilityLabel: "更多阅读工具", action: "tools")
    [chapters, settings, tools].forEach { toolsRow.addArrangedSubview($0) }

    slider.minimumValue = 0
    slider.isContinuous = true
    slider.tintColor = .secondaryLabel
    slider.accessibilityLabel = "阅读进度"
    slider.accessibilityIdentifier = "reader.scrubber"
    slider.setContentHuggingPriority(.defaultLow, for: .horizontal)
    slider.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    slider.addTarget(self, action: #selector(scrubBegan), for: .touchDown)
    slider.addTarget(self, action: #selector(scrubChanged), for: .valueChanged)
    slider.addTarget(self, action: #selector(scrubEnded), for: [.touchUpInside, .touchUpOutside])
    slider.addTarget(self, action: #selector(scrubCancelled), for: .touchCancel)
    let seek = UITapGestureRecognizer(target: self, action: #selector(tapTrack(_:)))
    seek.cancelsTouchesInView = false
    slider.addGestureRecognizer(seek)

    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let payload = call.arguments as? [String: Any] else {
        return result(FlutterMethodNotImplemented)
      }
      self?.update(payload)
      result(nil)
    }
    update(initial)
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { root }

  private func configure(_ button: UIButton, title: String?, symbol: String?, accessibilityLabel: String, action: String) {
    var style = UIButton.Configuration.plain()
    style.title = title
    style.image = symbol.flatMap { UIImage(systemName: $0) }
    style.imagePadding = 6
    style.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .subheadline)
    style.contentInsets = NSDirectionalEdgeInsets(top: 3, leading: 4, bottom: 3, trailing: 4)
    style.titleLineBreakMode = .byWordWrapping
    style.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
      var styled = attributes
      styled.font = UIFont.preferredFont(forTextStyle: .subheadline)
      return styled
    }
    button.configuration = style
    button.tintColor = .label
    button.titleLabel?.adjustsFontForContentSizeCategory = true
    button.accessibilityLabel = accessibilityLabel
    button.accessibilityIdentifier = "reader.\(action)"
    button.addAction(UIAction { [weak self] _ in self?.send(action) }, for: .primaryActionTriggered)
  }

  private func applyAppearance(_ snapshot: [String: Any]) {
    root.overrideUserInterfaceStyle = snapshot["dark"] as? Bool == true ? .dark : .light
    let opaque = snapshot["opaque"] as? Bool == true || UIAccessibility.isReduceTransparencyEnabled
    if #available(iOS 26.0, *), !opaque {
      material.effect = UIGlassEffect()
      material.cornerConfiguration = .uniformCorners(radius: .fixed(24))
      material.backgroundColor = .clear
    } else {
      material.effect = nil
      material.backgroundColor = .secondarySystemGroupedBackground
      material.layer.cornerCurve = .continuous
      material.layer.cornerRadius = 24
    }
  }

  private func placeControls(separate: Bool, sliderVisible: Bool, stackLabels: Bool) {
    for row in [navigationRow, sliderRow] {
      for item in row.arrangedSubviews {
        row.removeArrangedSubview(item)
        item.removeFromSuperview()
      }
    }
    sliderRow.isHidden = !separate || !sliderVisible
    navigationRow.addArrangedSubview(previous)
    if separate || !sliderVisible {
      let center = UIView()
      center.addSubview(page)
      page.translatesAutoresizingMaskIntoConstraints = false
      NSLayoutConstraint.activate([
        page.centerXAnchor.constraint(equalTo: center.centerXAnchor),
        page.topAnchor.constraint(equalTo: center.topAnchor),
        page.bottomAnchor.constraint(equalTo: center.bottomAnchor),
        page.leadingAnchor.constraint(greaterThanOrEqualTo: center.leadingAnchor),
        page.trailingAnchor.constraint(lessThanOrEqualTo: center.trailingAnchor),
      ])
      navigationRow.addArrangedSubview(center)
      if sliderVisible { sliderRow.addArrangedSubview(slider) }
    } else {
      navigationRow.addArrangedSubview(slider)
      navigationRow.addArrangedSubview(page)
    }
    navigationRow.addArrangedSubview(next)

    for tool in [chapters, settings, tools] {
      guard var configuration = tool.configuration else { continue }
      configuration.imagePlacement = stackLabels ? .top : .leading
      configuration.imagePadding = stackLabels ? 2 : 6
      tool.configuration = configuration
    }
  }

  private func update(_ snapshot: [String: Any]) {
    let count = snapshot["count"] as? Int ?? 0
    let priorCount = last["count"] as? Int ?? 0
    let reset = snapshot["chapter"] as? String != last["chapter"] as? String
      || snapshot["mode"] as? String != last["mode"] as? String || priorCount != count
    if last.isEmpty || ["dark", "opaque"].contains(where: { snapshot[$0] as? Bool != last[$0] as? Bool }) {
      applyAppearance(snapshot)
    }
    if last.isEmpty || (priorCount > 1) != (count > 1) ||
      ["separate", "stackLabels"].contains(where: { snapshot[$0] as? Bool != last[$0] as? Bool }) {
      placeControls(separate: snapshot["separate"] as? Bool == true, sliderVisible: count > 1,
        stackLabels: snapshot["stackLabels"] as? Bool == true)
    }
    if reset {
      dragged = false
      lastPreview = nil
      lastCommit = nil
      slider.maximumValue = Float(max(1, count - 1))
    }
    page.isEnabled = snapshot["canJump"] as? Bool == true
    if var configuration = page.configuration {
      configuration.title = snapshot["pageText"] as? String
      page.configuration = configuration
    }
    let speech = snapshot["pageSpeech"] as? String
    page.accessibilityLabel = page.isEnabled ? "跳转到指定页" : speech
    page.accessibilityValue = page.isEnabled ? speech : nil
    slider.accessibilityValue = speech
    previous.isEnabled = snapshot["previous"] as? Bool == true
    next.isEnabled = snapshot["next"] as? Bool == true
    if !dragged, !slider.isTracking, let index = snapshot["index"] as? Int {
      slider.value = Float(index)
      if index == lastCommit { lastCommit = nil }
    }
    last = snapshot
  }

  @objc private func scrubBegan() {
    dragged = true
    lastPreview = nil
    lastCommit = nil
  }

  @objc private func scrubChanged() {
    let index = Int(slider.value.rounded())
    if dragged || slider.isTracking {
      if lastPreview != index {
        lastPreview = index
        send("scrub", page: index)
      }
    } else if lastCommit != index {
      // VoiceOver changes commit immediately; they do not send touch events.
      lastCommit = index
      send("scrubEnd", page: index)
    }
  }

  @objc private func scrubEnded() {
    dragged = false
    let index = Int(slider.value.rounded())
    slider.value = Float(index)
    let dirty = lastPreview != nil || index != last["index"] as? Int
    lastPreview = nil
    if dirty, lastCommit != index {
      lastCommit = index
      send("scrubEnd", page: index)
    }
  }

  @objc private func tapTrack(_ gesture: UITapGestureRecognizer) {
    let track = slider.trackRect(forBounds: slider.bounds)
    guard track.width > 0 else { return }
    let x = gesture.location(in: slider).x
    let portion = min(1, max(0, (x - track.minX) / track.width))
    let fraction = slider.effectiveUserInterfaceLayoutDirection == .rightToLeft ? 1 - portion : portion
    let index = Int((Float(fraction) * slider.maximumValue).rounded())
    slider.setValue(Float(index), animated: false)
    dragged = false
    lastPreview = nil
    if index != last["index"] as? Int, lastCommit != index {
      lastCommit = index
      send("scrubEnd", page: index)
    }
  }

  @objc private func scrubCancelled() {
    dragged = false
    lastPreview = nil
    lastCommit = nil
    if let index = last["index"] as? Int { slider.value = Float(index) }
    send("scrubCancel")
  }

  private func send(_ id: String, page: Int? = nil) {
    var data: [String: Any] = ["id": id]
    if let page { data["page"] = page }
    channel.invokeMethod("action", arguments: data)
  }
}
