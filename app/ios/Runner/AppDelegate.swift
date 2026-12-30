import Flutter
import StoreKit
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let testNotification = TestNotification()
  private let purchaseRestore = PurchaseRestore()
  private let accountExport = AccountExportPicker()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      accountExport.register(with: controller)
      testNotification.register(with: controller)
      purchaseRestore.register(with: controller)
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


// Keep the notification delegate alive even when the settings route closes.
private final class TestNotification: NSObject, UNUserNotificationCenterDelegate {
  private let identifier = "citymate_test"

  func register(with controller: FlutterViewController) {
    UNUserNotificationCenter.current().delegate = self
    let channel = FlutterMethodChannel(
      name: "citymate/notifications", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, reply in
      if call.method == "timeZone" {
        reply(TimeZone.autoupdatingCurrent.identifier)
        return
      }
      guard call.method == "sendTest" else {
        reply(FlutterMethodNotImplemented)
        return
      }
      self.post(reply)
    }
  }

  private func post(_ reply: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    center.getNotificationSettings { settings in
      guard settings.authorizationStatus == .authorized ||
        settings.authorizationStatus == .provisional else {
        DispatchQueue.main.async { reply("blocked") }
        return
      }
      let quiet = settings.authorizationStatus == .provisional || settings.alertSetting != .enabled
      let content = UNMutableNotificationContent()
      content.title = "Test bildirimi"
      content.body = "CityMate bildirimlerini bu cihazda görebiliyorsun."
      content.sound = .default
      let request = UNNotificationRequest(
        identifier: self.identifier, content: content, trigger: nil)
      center.add(request) { error in
        DispatchQueue.main.async {
          reply(error == nil ? (quiet ? "quiet" : "accepted") : "failed")
        }
      }
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    guard notification.request.identifier == identifier else {
      completionHandler([])
      return
    }
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound])
    } else {
      completionHandler([.alert, .sound])
    }
  }
}

// Sync is only requested after a deliberate user action. Never start or
// finish a purchase here. The server verifies ownership and current status.
private final class PurchaseRestore {
  private var busy = false

  func register(with controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "citymate/purchases", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, reply in
      guard call.method == "restore" else {
        reply(FlutterMethodNotImplemented)
        return
      }
      guard #available(iOS 15.0, *) else {
        reply(FlutterError(code: "unsupported", message: nil, details: nil))
        return
      }
      guard let self = self, !self.busy,
        let args = call.arguments as? [String: Any],
        let products = args["products"] as? [String], !products.isEmpty
      else {
        reply(FlutterError(code: "unavailable", message: nil, details: nil))
        return
      }
      self.busy = true
      Task { @MainActor in
        defer { self.busy = false }
        do {
          try await AppStore.sync()
          var originals = Set<String>()
          var unverified = false
          for await entitlement in StoreKit.Transaction.currentEntitlements {
            switch entitlement {
            case .verified(let transaction):
              if transaction.productType == .autoRenewable,
                products.contains(transaction.productID), transaction.revocationDate == nil {
                originals.insert(String(transaction.originalID))
              }
            case .unverified(let transaction, _):
              if products.contains(transaction.productID) { unverified = true }
            }
          }
          if unverified && originals.isEmpty {
            reply(FlutterError(code: "unavailable", message: nil, details: nil))
          } else {
            reply(Array(originals))
          }
        } catch StoreKitError.userCancelled {
          reply(FlutterError(code: "cancelled", message: nil, details: nil))
        } catch {
          reply(FlutterError(code: "unavailable", message: nil, details: nil))
        }
      }
    }
  }
}
