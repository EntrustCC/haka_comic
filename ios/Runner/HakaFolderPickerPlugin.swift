import Flutter
import UIKit
import MobileCoreServices
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

final class HakaFolderPickerPlugin: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  static let pluginKey = "HakaFolderPickerPlugin"
  private static let channelName = "haka_comic/folder_picker"

  private var pendingResult: FlutterResult?
  private var options = FolderSnapshot()

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    let instance = HakaFolderPickerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "pickDirectorySnapshot" else {
      result(FlutterMethodNotImplemented)
      return
    }

    guard pendingResult == nil else {
      result(
        FlutterError(
          code: "busy",
          message: "Another folder picker request is already running.",
          details: nil
        )
      )
      return
    }

    let args = call.arguments as? [String: Any]
    options = FolderSnapshot(
      recursive: args?["recursive"] as? Bool ?? true,
      includeFiles: args?["includeFiles"] as? Bool ?? true
    )
    pendingResult = result
    presentPicker()
  }

  private func presentPicker() {
    DispatchQueue.main.async {
      guard let presenter = self.topViewController() else {
        self.finish(
          error: FlutterError(
            code: "unavailable",
            message: "Unable to present folder picker.",
            details: nil
          )
        )
        return
      }

      let picker: UIDocumentPickerViewController
      if #available(iOS 14.0, *) {
        picker = UIDocumentPickerViewController(
          forOpeningContentTypes: [UTType.folder],
          asCopy: false
        )
      } else {
        picker = UIDocumentPickerViewController(
          documentTypes: [kUTTypeFolder as String],
          in: .open
        )
      }

      picker.delegate = self
      picker.allowsMultipleSelection = false
      self.configurePopoverIfNeeded(for: picker, presenter: presenter)
      presenter.present(picker, animated: true)
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(value: nil)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let folderURL = urls.first else {
      finish(value: nil)
      return
    }

    // 只在主线程操作选择器和 Flutter 回调。文件提供商的读取和复制可能很慢。
    let request = options
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        let cacheRoot = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
          .appendingPathComponent("folder_picker", isDirectory: true)
        let snapshot = try request.create(from: folderURL, cacheRoot: cacheRoot)
        DispatchQueue.main.async {
          self.finish(value: snapshot)
        }
      } catch {
        DispatchQueue.main.async {
          self.finish(
            error: FlutterError(
              code: "snapshot_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
      }
    }
  }

  private func finish(value: Any?) {
    pendingResult?(value)
    pendingResult = nil
  }

  private func finish(error: FlutterError) {
    pendingResult?(error)
    pendingResult = nil
  }

  private func topViewController(base: UIViewController? = nil) -> UIViewController? {
    let controller = base ?? keyWindow()?.rootViewController

    if let navigationController = controller as? UINavigationController {
      return topViewController(base: navigationController.visibleViewController)
    }

    if let tabBarController = controller as? UITabBarController {
      return topViewController(base: tabBarController.selectedViewController)
    }

    if let presentedViewController = controller?.presentedViewController {
      return topViewController(base: presentedViewController)
    }

    return controller
  }

  private func keyWindow() -> UIWindow? {
    let activeScenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive }

    for scene in activeScenes {
      if let window = scene.windows.first(where: { $0.isKeyWindow }) {
        return window
      }
    }

    return UIApplication.shared.windows.first(where: { $0.isKeyWindow })
  }

  private func configurePopoverIfNeeded(
    for controller: UIViewController,
    presenter: UIViewController
  ) {
    guard let popover = controller.popoverPresentationController else {
      return
    }

    popover.sourceView = presenter.view
    popover.sourceRect = CGRect(
      x: presenter.view.bounds.midX,
      y: presenter.view.bounds.midY,
      width: 1,
      height: 1
    )
    popover.permittedArrowDirections = []
  }
}
