import Flutter
import UIKit

/// 同一个原生视图内的两个输入框，交给 iOS 识别为一组登录凭据。
/// 不向 Dart 逐键同步密码，也不把密码写入配置、日志或恢复状态。
final class CcCredentialsFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    CcCredentialsView(frame: frame, viewId: viewId, arguments: args, messenger: messenger)
  }
}

private final class CcCredentialsView: NSObject, FlutterPlatformView, UITextFieldDelegate {
  private let container: UIView
  private let account = UITextField()
  private let password = UITextField()
  private let reveal = UIButton(type: .system)
  private let submit = UIButton(type: .system)
  private let channel: FlutterMethodChannel
  private var submitting = false

  init(frame: CGRect, viewId: Int64, arguments args: Any?, messenger: FlutterBinaryMessenger) {
    container = UIView(frame: frame)
    channel = FlutterMethodChannel(name: "cc_comic/credentials/\(viewId)", binaryMessenger: messenger)
    super.init()
    let group = UIView()
    let rowInset: CGFloat = 16
    let iconWidth: CGFloat = 22
    let iconSpacing: CGFloat = 12
    let revealHitWidth: CGFloat = 44
    group.backgroundColor = .secondarySystemGroupedBackground
    group.layer.cornerCurve = .continuous
    group.layer.cornerRadius = 20
    group.clipsToBounds = true
    group.insetsLayoutMarginsFromSafeArea = false
    group.directionalLayoutMargins = NSDirectionalEdgeInsets(
      top: 0, leading: rowInset, bottom: 0, trailing: rowInset
    )

    configure(account, label: "账号")
    account.textContentType = .username
    account.clearButtonMode = .whileEditing
    account.returnKeyType = .next
    configure(password, label: "密码")
    password.textContentType = .password
    password.isSecureTextEntry = true
    password.returnKeyType = .go
    reveal.tintColor = .secondaryLabel
    reveal.setPreferredSymbolConfiguration(.init(pointSize: 17), forImageIn: .normal)
    reveal.addTarget(self, action: #selector(togglePassword), for: .touchUpInside)
    updateReveal()
    let accountIcon = makeIcon("person")
    let passwordIcon = makeIcon("lock")
    let separator = UIView()
    separator.backgroundColor = .separator
    for item in [account, password, accountIcon, passwordIcon, separator, reveal] {
      item.translatesAutoresizingMaskIntoConstraints = false
      group.addSubview(item)
    }
    group.accessibilityElements = [account, password, reveal]

    var style: UIButton.Configuration
    if #available(iOS 26.0, *) {
      style = .prominentGlass()
    } else {
      style = .filled()
    }
    style.cornerStyle = .capsule
    style.title = "登录"
    style.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
      var outgoing = incoming
      outgoing.font = .preferredFont(forTextStyle: .headline)
      return outgoing
    }
    submit.configuration = style
    submit.accessibilityLabel = "登录"
    submit.addTarget(self, action: #selector(signIn), for: .primaryActionTriggered)
    for item in [group, submit] {
      item.translatesAutoresizingMaskIntoConstraints = false
      container.addSubview(item)
    }
    let margins = group.layoutMarginsGuide
    NSLayoutConstraint.activate([
      group.topAnchor.constraint(equalTo: container.topAnchor),
      group.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      group.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      accountIcon.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
      accountIcon.centerYAnchor.constraint(equalTo: account.centerYAnchor),
      accountIcon.widthAnchor.constraint(equalToConstant: iconWidth),
      passwordIcon.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
      passwordIcon.centerYAnchor.constraint(equalTo: password.centerYAnchor),
      passwordIcon.widthAnchor.constraint(equalTo: accountIcon.widthAnchor),
      account.topAnchor.constraint(equalTo: group.topAnchor),
      account.leadingAnchor.constraint(equalTo: accountIcon.trailingAnchor, constant: iconSpacing),
      account.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
      account.heightAnchor.constraint(equalTo: password.heightAnchor),
      separator.leadingAnchor.constraint(equalTo: account.leadingAnchor),
      separator.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
      separator.centerYAnchor.constraint(equalTo: group.centerYAnchor),
      separator.heightAnchor.constraint(equalToConstant: 0.5),
      password.topAnchor.constraint(equalTo: account.bottomAnchor),
      password.bottomAnchor.constraint(equalTo: group.bottomAnchor),
      password.leadingAnchor.constraint(equalTo: account.leadingAnchor),
      password.trailingAnchor.constraint(equalTo: reveal.leadingAnchor, constant: -8),
      // 眼睛图标与首列图标镜像对齐，点击区域保持 44 × 44 pt。
      reveal.trailingAnchor.constraint(equalTo: margins.trailingAnchor, constant: (revealHitWidth - iconWidth) / 2),
      reveal.centerYAnchor.constraint(equalTo: password.centerYAnchor),
      reveal.widthAnchor.constraint(equalToConstant: revealHitWidth),
      reveal.heightAnchor.constraint(equalTo: reveal.widthAnchor),
      submit.topAnchor.constraint(equalTo: group.bottomAnchor, constant: 20),
      submit.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      submit.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      submit.heightAnchor.constraint(equalTo: account.heightAnchor),
      submit.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    update(args as? [String: Any] ?? [:])
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "update":
        self?.update(call.arguments as? [String: Any] ?? [:])
      case "dismiss":
        self?.container.endEditing(true)
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(nil)
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func view() -> UIView { container }

  private func configure(_ field: UITextField, label: String) {
    field.delegate = self
    field.placeholder = label
    field.accessibilityLabel = label
    field.textAlignment = .natural
    field.autocapitalizationType = .none
    field.autocorrectionType = .no
    field.spellCheckingType = .no
    field.smartQuotesType = .no
    field.smartDashesType = .no
    field.font = .preferredFont(forTextStyle: .body)
    field.adjustsFontForContentSizeCategory = true
  }

  private func makeIcon(_ symbol: String) -> UIImageView {
    let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 17)))
    icon.tintColor = .secondaryLabel
    icon.contentMode = .center
    icon.isAccessibilityElement = false
    return icon
  }

  private func update(_ args: [String: Any]) {
    container.overrideUserInterfaceStyle = args["dark"] as? Bool == true ? .dark : .light
    if let tint = args["tint"] as? NSNumber {
      let rgb = tint.uint32Value
      container.tintColor = UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
        green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
  }

  private func updateReveal() {
    let hidden = password.isSecureTextEntry
    reveal.setImage(UIImage(systemName: hidden ? "eye" : "eye.slash"), for: .normal)
    reveal.accessibilityLabel = hidden ? "显示密码" : "隐藏密码"
  }

  @objc private func togglePassword() {
    let value = password.text
    password.isSecureTextEntry.toggle()
    password.text = value
    updateReveal()
  }

  func textFieldShouldReturn(_ textField: UITextField) -> Bool {
    if textField === account {
      password.becomeFirstResponder()
    } else {
      signIn()
    }
    return false
  }

  @objc private func signIn() {
    guard !submitting else { return }
    let name = (account.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let secret = password.text ?? ""
    if name.isEmpty { account.becomeFirstResponder(); return }
    if secret.isEmpty { password.becomeFirstResponder(); return }
    container.endEditing(true)
    setBusy(true)
    channel.invokeMethod("submit", arguments: ["account": name, "password": secret]) { [weak self] result in
      guard let self else { return }
      // 登录成功时保留字段直到视图移除，系统密码管理器才能识别登录。
      if result as? Bool != true { self.setBusy(false) }
    }
  }

  private func setBusy(_ busy: Bool) {
    submitting = busy
    account.isUserInteractionEnabled = !busy
    password.isUserInteractionEnabled = !busy
    reveal.isEnabled = !busy
    submit.isEnabled = !busy
    submit.configuration?.showsActivityIndicator = busy
    submit.configuration?.title = busy ? nil : "登录"
    submit.accessibilityLabel = busy ? "正在登录" : "登录"
  }
}
