import Flutter
import UIKit
import XCTest
@testable import Runner

final class RunnerTests: XCTestCase {
  @MainActor
  func testSystemAlertsDoNotCrashAndPageJumpFinishesOnce() async throws {
    let scene: UIWindowScene = try await waitUntil {
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        .first { $0.activationState == .foregroundActive }
    }
    let priorWindow = scene.windows.first(where: { $0.isKeyWindow })
    let window = UIWindow(windowScene: scene)
    let root = UIViewController()
    root.view.backgroundColor = .systemBackground
    window.rootViewController = root
    window.makeKeyAndVisible()
    defer {
      window.isHidden = true
      priorWindow?.makeKey()
    }

    let bridge = CcNativeUiPlugin()
    var confirmations: [Bool] = []
    bridge.handle(FlutterMethodCall(methodName: "confirm", arguments: [
      "title": "Fixture confirmation", "dark": false,
    ])) { result in
      if let value = result as? Bool { confirmations.append(value) }
    }
    let confirmation: UIAlertController = try await waitUntil {
      guard let alert = root.presentedViewController as? UIAlertController,
        !alert.isBeingPresented else { return nil }
      return alert
    }
    XCTAssertEqual(confirmation.title, "Fixture confirmation")
    // A host or system dismissal must not leave the bridge permanently busy.
    await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
      confirmation.dismiss(animated: false) { done.resume() }
    }
    let confirmed: Bool = try await waitUntil { confirmations.first }
    XCTAssertFalse(confirmed)
    XCTAssertEqual(confirmations.count, 1)

    var values: [Int] = []
    bridge.handle(FlutterMethodCall(methodName: "pickPage", arguments: [
      "currentPage": 1, "pages": 231, "dark": true,
    ])) { result in
      if let value = result as? Int { values.append(value) }
    }
    let picker: UIAlertController = try await waitUntil {
      guard let alert = root.presentedViewController as? UIAlertController,
        !alert.isBeingPresented else { return nil }
      return alert
    }
    XCTAssertEqual(picker.title, "跳转到页码")
    XCTAssertEqual(picker.message, "当前第 1 页，可输入 1–231")
    XCTAssertEqual(picker.overrideUserInterfaceStyle, .dark)
    let input = try XCTUnwrap(picker.textFields?.first)
    let jump = try XCTUnwrap(picker.preferredAction)
    XCTAssertEqual(input.keyboardType, .asciiCapableNumberPad)
    XCTAssertTrue(picker.actions.contains { $0.style == .cancel })
    XCTAssertFalse(jump.isEnabled)

    input.text = "232"
    input.sendActions(for: .editingChanged)
    XCTAssertFalse(jump.isEnabled)
    input.text = "231"
    input.sendActions(for: .editingChanged)
    XCTAssertTrue(jump.isEnabled)
    input.sendActions(for: .editingDidEndOnExit)
    input.sendActions(for: .editingDidEndOnExit)
    let result: Int = try await waitUntil { values.first }
    XCTAssertEqual(result, 231)
    XCTAssertEqual(values, [231])
  }

  @MainActor
  private func waitUntil<T>(_ condition: () -> T?) async throws -> T {
    for _ in 0..<100 {
      if let value = condition() { return value }
      try await Task.sleep(nanoseconds: 50_000_000)
    }
    throw NSError(
      domain: "NativeAlertSmoke", code: 1,
      userInfo: [NSLocalizedDescriptionKey: "Native alert did not reach the expected state."]
    )
  }
}
