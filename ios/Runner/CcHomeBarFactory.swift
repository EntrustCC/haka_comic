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
      let item = UINavigationItem()
      // 使用标准 bar button items，让系统负责玻璃分组与菜单动效。
      item.rightBarButtonItems = [
        actionItem(title: "设置", image: "gearshape", route: "/settings"),
        actionItem(title: "通知", image: "bell", route: "/notifications"),
        actionItem(title: "搜索", image: "magnifyingglass", route: "/search"),
      ]
      navigationBar.items = [item]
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

  private func actionItem(title: String, image: String, route: String) -> UIBarButtonItem {
    let action = UIAction(title: title, image: UIImage(systemName: image)) { [weak self] _ in
      self?.channel.invokeMethod("action", arguments: route)
    }
    let item = UIBarButtonItem(primaryAction: action)
    item.accessibilityLabel = title
    return item
  }

  private func update(_ args: [String: Any]) {
    container.overrideUserInterfaceStyle = args["dark"] as? Bool == true ? .dark : .light
    navigationBar?.topItem?.title = args["title"] as? String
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
      navigationBar?.topItem?.rightBarButtonItems?.forEach { $0.tintColor = tint }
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
