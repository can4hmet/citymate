import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let accountExport = AccountExportPicker()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      accountExport.register(with: controller)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

// Pick the destination first. Avoid staging a plaintext account file in the
// application sandbox or creating a copy before the session is revalidated.
private final class AccountExportPicker: NSObject, UIDocumentPickerDelegate {
  private var bridge: FlutterMethodChannel?
  private var pending: FlutterResult?
  private var directory: URL?

  func register(with controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "citymate/account_export", binaryMessenger: controller.binaryMessenger)
    bridge = channel
    channel.setMethodCallHandler { [weak self, weak controller, weak channel] call, reply in
      guard let self = self else {
        reply(FlutterError(code: "inactive", message: nil, details: nil))
        return
      }
      switch call.method {
      case "choose":
        guard let controller = controller, controller.presentedViewController == nil,
          controller.viewIfLoaded?.window != nil, self.pending == nil, self.directory == nil
        else {
          reply(FlutterError(code: "picker", message: nil, details: nil))
          return
        }
        let picker = UIDocumentPickerViewController(documentTypes: ["public.folder"], in: .open)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        self.pending = reply
        controller.present(picker, animated: true)
      case "write":
        guard let folder = self.directory, let request = call.arguments as? NSNumber,
          let channel = channel
        else {
          reply(FlutterError(code: "destination", message: nil, details: nil))
          return
        }
        self.directory = nil
        self.write(request, to: folder, channel: channel, reply: reply)
      case "discard":
        self.directory = nil
        reply(nil)
      default:
        reply(FlutterMethodNotImplemented)
      }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(urls.first)
  }

  private func finish(_ folder: URL?) {
    guard let reply = pending else { return }
    pending = nil
    directory = folder
    reply(folder != nil)
  }

  private func write(
    _ request: NSNumber, to folder: URL, channel: FlutterMethodChannel,
    reply: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      guard folder.startAccessingSecurityScopedResource() else {
        DispatchQueue.main.async {
          reply(FlutterError(code: "access", message: nil, details: nil))
        }
        return
      }
      defer { folder.stopAccessingSecurityScopedResource() }
      let name = "CityMate-\(UUID().uuidString).json"
      let target = folder.appendingPathComponent(name, isDirectory: false)
      var error: NSError?
      var written = false
      NSFileCoordinator(filePresenter: nil).coordinate(
        writingItemAt: target, options: [], error: &error
      ) { url in
        // Coordination may wait for iCloud. Ask for the payload only once
        // the destination is ready. Never block the main thread.
        let ready = DispatchSemaphore(value: 0)
        var payload: Data?
        DispatchQueue.main.async {
          channel.invokeMethod("payload", arguments: request) { result in
            payload = (result as? FlutterStandardTypedData)?.data
            ready.signal()
          }
        }
        guard ready.wait(timeout: .now() + 20) == .success, let data = payload else { return }
        do {
          guard !FileManager.default.fileExists(atPath: url.path) else { return }
          try data.write(to: url, options: .atomic)
          written = true
        } catch {
          // Never send the selected path or provider details back to Flutter.
        }
      }
      let saved = written && error == nil
      DispatchQueue.main.async {
        reply(saved)
      }
    }
  }
}
