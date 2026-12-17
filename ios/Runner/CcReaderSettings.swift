import Flutter
import UIKit

/// Present the whole reader form in one native sheet. Building each slider as a
/// Flutter platform view would split the clipping and scrolling into layers.
final class CcReaderSettingsPresenter: NSObject, UIAdaptivePresentationControllerDelegate {
  private let messenger: FlutterBinaryMessenger
  private let presenter: () -> UIViewController?
  private var current: CcReaderSettingsController?
  private var pending: FlutterResult?

  static func register(
    with registrar: FlutterPluginRegistrar,
    presenter: @escaping () -> UIViewController?
  ) {
    let owner = CcReaderSettingsPresenter(messenger: registrar.messenger(), presenter: presenter)
    let channel = FlutterMethodChannel(name: "cc_comic/reader_settings", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in owner.handle(call, result: result) }
  }

  private init(messenger: FlutterBinaryMessenger, presenter: @escaping () -> UIViewController?) {
    self.messenger = messenger
    self.presenter = presenter
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "present" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard pending == nil, let host = presenter(),
      host.viewIfLoaded?.window != nil, host.presentedViewController == nil,
      !(host is UIAlertController), !host.isBeingDismissed, !host.isBeingPresented
    else {
      result(FlutterError(code: "presenter_unavailable", message: "无法显示阅读设置", details: nil))
      return
    }
    guard let arguments = call.arguments as? [String: Any],
      let id = arguments["session"] as? NSNumber,
      let rawGroups = arguments["groups"] as? [[String: Any]], !rawGroups.isEmpty
    else {
      result(FlutterError(code: "invalid_settings", message: "无效的阅读设置", details: nil))
      return
    }
    let groups = rawGroups.compactMap(CcReaderSettingsController.Group.init)
    guard groups.count == rawGroups.count, !groups.isEmpty else {
      result(FlutterError(code: "invalid_settings", message: "无效的阅读设置", details: nil))
      return
    }
    let events = FlutterMethodChannel(
      name: "cc_comic/reader_settings/\(id.intValue)", binaryMessenger: messenger
    )
    let animate = arguments["disableAnimations"] as? Bool != true && !UIAccessibility.isReduceMotionEnabled
    let controller = CcReaderSettingsController(groups: groups, animate: animate) { id, value in
      events.invokeMethod("changed", arguments: ["id": id, "value": value])
    }
    controller.onClosed = { [weak self] in self?.finish() }
    let navigation = UINavigationController(rootViewController: controller)
    navigation.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    navigation.modalPresentationStyle = .pageSheet
    navigation.sheetPresentationController?.detents = [.large()]
    navigation.sheetPresentationController?.prefersGrabberVisible = true
    navigation.presentationController?.delegate = self
    current = controller
    pending = result
    host.present(navigation, animated: animate)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finish()
  }

  private func finish() {
    guard let reply = pending else { return }
    let changes = current?.changes ?? [:]
    pending = nil
    current = nil
    reply(changes)
  }
}

private final class CcReaderSettingsController: UIViewController {
  struct Group {
    let title: String
    let rows: [Row]

    init?(_ data: [String: Any]) {
      guard let title = data["title"] as? String, !title.isEmpty,
        let raw = data["rows"] as? [[String: Any]], !raw.isEmpty
      else { return nil }
      let rows = raw.compactMap(Row.init)
      guard rows.count == raw.count else { return nil }
      self.title = title
      self.rows = rows
    }
  }

  struct Row {
    enum Kind {
      case toggle(Bool)
      case slider(value: Double, min: Double, max: Double, steps: Int, unit: String,
                  description: String, minimumLabel: String, maximumLabel: String)
    }

    let id: String
    let title: String
    let kind: Kind

    init?(_ data: [String: Any]) {
      guard let id = data["id"] as? String, !id.isEmpty,
        let title = data["title"] as? String, !title.isEmpty else { return nil }
      self.id = id
      self.title = title
      if data["steps"] != nil {
        guard let value = (data["value"] as? NSNumber)?.doubleValue, value.isFinite,
          let min = (data["min"] as? NSNumber)?.doubleValue, min.isFinite,
          let max = (data["max"] as? NSNumber)?.doubleValue, max.isFinite, max > min,
          let steps = (data["steps"] as? NSNumber)?.intValue, (1...100).contains(steps),
          let unit = data["unit"] as? String, let description = data["description"] as? String,
          let minimum = data["minimumLabel"] as? String, let maximum = data["maximumLabel"] as? String
        else { return nil }
        kind = .slider(value: value, min: min, max: max, steps: steps, unit: unit,
          description: description, minimumLabel: minimum, maximumLabel: maximum)
      } else {
        guard let value = data["value"] as? Bool else { return nil }
        kind = .toggle(value)
      }
    }
  }

  private let groups: [Group]
  private let animate: Bool
  private let onChange: (String, Any) -> Void
  private(set) var changes: [String: Any] = [:]
  var onClosed: (() -> Void)?

  init(groups: [Group], animate: Bool, onChange: @escaping (String, Any) -> Void) {
    self.groups = groups
    self.animate = animate
    self.onChange = onChange
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) { nil }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "阅读设置"
    navigationItem.largeTitleDisplayMode = .never
    navigationItem.rightBarButtonItem = UIBarButtonItem(
      title: "完成", style: .done, target: self, action: #selector(done)
    )
    view.backgroundColor = .systemGroupedBackground

    let scroll = UIScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(scroll)
    let contents = UIStackView()
    contents.axis = .vertical
    contents.spacing = 20
    contents.translatesAutoresizingMaskIntoConstraints = false
    scroll.addSubview(contents)
    NSLayoutConstraint.activate([
      scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      scroll.topAnchor.constraint(equalTo: view.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      contents.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 16),
      contents.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -16),
      contents.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 12),
      contents.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
      contents.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32),
    ])
    groups.forEach { contents.addArrangedSubview(makeGroup($0)) }
  }

  @objc private func done() {
    navigationController?.dismiss(animated: animate) { [weak self] in self?.onClosed?() }
  }

  private func label(_ text: String, style: UIFont.TextStyle = .body, color: UIColor = .label) -> UILabel {
    let label = UILabel()
    label.font = .preferredFont(forTextStyle: style)
    label.adjustsFontForContentSizeCategory = true
    label.numberOfLines = 0
    label.text = text
    label.textColor = color
    return label
  }

  private func makeGroup(_ group: Group) -> UIView {
    let wrapper = UIStackView()
    wrapper.axis = .vertical
    wrapper.spacing = 6
    let heading = label(group.title, style: .footnote, color: .secondaryLabel)
    heading.accessibilityTraits.insert(.header)
    wrapper.addArrangedSubview(heading)
    let card = UIStackView()
    card.axis = .vertical
    card.backgroundColor = .secondarySystemGroupedBackground
    card.layer.cornerRadius = 14
    card.layer.cornerCurve = .continuous
    card.clipsToBounds = true
    for (index, row) in group.rows.enumerated() {
      if index > 0 {
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        card.addArrangedSubview(divider)
      }
      card.addArrangedSubview(makeRow(row))
    }
    wrapper.addArrangedSubview(card)
    return wrapper
  }

  private func makeRow(_ row: Row) -> UIView {
    let stack = UIStackView()
    stack.isLayoutMarginsRelativeArrangement = true
    stack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 9, leading: 16, bottom: 9, trailing: 16)
    stack.spacing = 8

    switch row.kind {
    case .toggle(let selected):
      stack.axis = .horizontal
      stack.alignment = .center
      stack.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
      let title = label(row.title)
      title.isAccessibilityElement = false
      stack.addArrangedSubview(title)

      let control = UISwitch()
      control.isOn = selected
      control.accessibilityLabel = row.title
      control.accessibilityIdentifier = "reader.settings.\(row.id)"
      control.setContentHuggingPriority(.required, for: .horizontal)
      control.setContentCompressionResistancePriority(.required, for: .horizontal)
      control.addAction(UIAction { [weak self, weak control] _ in
        guard let control else { return }
        self?.record(row.id, control.isOn)
      }, for: .valueChanged)
      stack.addArrangedSubview(control)

    case .slider(let value, let min, let max, let steps, let unit, let description, let minimum, let maximum):
      stack.axis = .vertical
      let title = label(row.title)
      let valueLabel = label("", style: .subheadline, color: .secondaryLabel)
      title.isAccessibilityElement = false
      valueLabel.isAccessibilityElement = false
      let heading = UIStackView(arrangedSubviews: [title, valueLabel])
      heading.spacing = 6
      heading.distribution = .equalSpacing
      func adaptHeading(_ heading: UIStackView) {
        let large = heading.traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        heading.axis = large ? .vertical : .horizontal
        heading.alignment = large ? .fill : .firstBaseline
      }
      heading.registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) {
        (heading: UIStackView, _) in adaptHeading(heading)
      }
      adaptHeading(heading)
      stack.addArrangedSubview(heading)

      let control = CcSettingsSlider()
      control.steps = steps
      control.value = Float(((Swift.min(max, Swift.max(min, value)) - min) / (max - min)
        * Double(steps)).rounded()) / Float(steps)
      control.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
      control.accessibilityLabel = row.title
      control.accessibilityIdentifier = "reader.settings.\(row.id)"
      control.isContinuous = true
      if #available(iOS 26.0, *) {
        control.trackConfiguration = UISlider.TrackConfiguration(numberOfTicks: steps + 1)
      }
      var last = control.snappedIndex
      func display(_ control: CcSettingsSlider, _ index: Int) -> Double {
        let number = min + (max - min) * Double(index) / Double(steps)
        let text = unit == "张" ? "\(Int(number.rounded())) 张" : "\(Int((number * 100).rounded()))% \(unit)"
        valueLabel.text = text
        control.accessibilityValue = text
        return number
      }
      _ = display(control, last)
      control.addAction(UIAction { [weak self, weak control] _ in
        guard let control else { return }
        let index = control.snappedIndex
        let number = display(control, index)
        if !control.isTracking { control.snap() }
        if index != last {
          last = index
          self?.record(row.id, number)
        }
      }, for: .valueChanged)
      control.addAction(UIAction { [weak control] _ in control?.snap() },
        for: [.touchUpInside, .touchUpOutside, .touchCancel])
      stack.addArrangedSubview(control)

      let left = label(minimum, style: .caption1, color: .secondaryLabel)
      let right = label(maximum, style: .caption1, color: .secondaryLabel)
      left.isAccessibilityElement = false
      right.isAccessibilityElement = false
      let ranges = UIStackView(arrangedSubviews: [left, right])
      ranges.distribution = .equalSpacing
      stack.addArrangedSubview(ranges)
      stack.addArrangedSubview(label(description, style: .footnote, color: .secondaryLabel))
    }
    return stack
  }

  private func record(_ id: String, _ value: Any) {
    changes[id] = value
    onChange(id, value)
  }
}

/// A real UISlider, with discrete VoiceOver steps on iOS 18 as well as iOS 26.
private final class CcSettingsSlider: UISlider {
  var steps = 1
  var snappedIndex: Int { min(steps, max(0, Int((value * Float(steps)).rounded()))) }
  func snap() { value = Float(snappedIndex) / Float(steps) }

  override func accessibilityIncrement() { adjust(by: 1) }
  override func accessibilityDecrement() { adjust(by: -1) }

  private func adjust(by delta: Int) {
    let current = snappedIndex
    let target = min(steps, max(0, current + delta))
    if target == current { return }
    value = Float(target) / Float(steps)
    sendActions(for: .valueChanged)
  }
}
