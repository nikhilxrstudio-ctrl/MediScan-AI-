import EventKit
import EventKitUI
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, EKEventEditViewDelegate {
  private static let deviceActionsChannelName = "com.example.mediscan_ai/device_actions"
  private var deviceActionsChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let messenger = engineBridge.pluginRegistry.registrar(
      forPlugin: "DeviceActionsPlugin"
    )?.messenger() {
      let channel = FlutterMethodChannel(
        name: AppDelegate.deviceActionsChannelName,
        binaryMessenger: messenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handleDeviceAction(call: call, result: result)
      }
      deviceActionsChannel = channel
    }
  }

  private func handleDeviceAction(call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]

    switch call.method {
    case "openCalendarReminder":
      guard let startMs = (args?["startTimeMs"] as? NSNumber)?.doubleValue,
            let endMs = (args?["endTimeMs"] as? NSNumber)?.doubleValue else {
        result(false)
        return
      }
      let title = (args?["title"] as? String) ?? ""
      let description = (args?["description"] as? String) ?? ""
      let location = (args?["location"] as? String) ?? ""
      openCalendarEditor(
        startDate: Date(timeIntervalSince1970: startMs / 1000.0),
        endDate: Date(timeIntervalSince1970: endMs / 1000.0),
        title: title,
        description: description,
        location: location,
        result: result
      )

    case "dialPhoneNumber":
      let rawPhone = ((args?["phoneNumber"] as? String) ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
      guard !rawPhone.isEmpty,
            let telUrl = URL(string: "tel://\(rawPhone)") else {
        result(false)
        return
      }
      DispatchQueue.main.async {
        UIApplication.shared.open(telUrl, options: [:]) { opened in
          result(opened)
        }
      }

    case "openExternalUrl":
      let rawUrl = ((args?["url"] as? String) ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
      guard let url = URL(string: rawUrl),
            url.scheme == "https" || url.scheme == "http" else {
        result(false)
        return
      }
      DispatchQueue.main.async {
        UIApplication.shared.open(url, options: [:]) { opened in
          result(opened)
        }
      }

    case "getAppInfo":
      let versionName = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
      let buildRaw = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
      let buildNumber = Int(buildRaw) ?? 1
      result([
        "versionName": versionName,
        "buildNumber": buildNumber,
      ])

    case "getUpdatesDirectory":
      result(nil)

    case "installApk":
      result("UNSUPPORTED")

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func openCalendarEditor(
    startDate: Date,
    endDate: Date,
    title: String,
    description: String,
    location: String,
    result: @escaping FlutterResult
  ) {
    let eventStore = EKEventStore()
    let presentEditor: () -> Void = { [weak self] in
      DispatchQueue.main.async {
        guard let self, let rootVc = self.topViewController() else {
          self?.openCalendarFallbackUrl(startDate: startDate, result: result)
          return
        }

        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        if !description.isEmpty {
          event.notes = description
        }
        if !location.isEmpty {
          event.location = location
        }
        event.calendar = eventStore.defaultCalendarForNewEvents

        let editor = EKEventEditViewController()
        editor.eventStore = eventStore
        editor.event = event
        editor.editViewDelegate = self
        rootVc.present(editor, animated: true) {
          result(true)
        }
      }
    }

    if #available(iOS 17.0, *) {
      eventStore.requestWriteOnlyAccessToEvents { granted, _ in
        if granted {
          presentEditor()
        } else {
          self.openCalendarFallbackUrl(startDate: startDate, result: result)
        }
      }
    } else {
      eventStore.requestAccess(to: .event) { granted, _ in
        if granted {
          presentEditor()
        } else {
          self.openCalendarFallbackUrl(startDate: startDate, result: result)
        }
      }
    }
  }

  private func openCalendarFallbackUrl(startDate: Date, result: @escaping FlutterResult) {
    let interval = startDate.timeIntervalSinceReferenceDate
    guard let url = URL(string: "calshow:\(interval)") else {
      result(false)
      return
    }
    DispatchQueue.main.async {
      UIApplication.shared.open(url, options: [:]) { opened in
        result(opened)
      }
    }
  }

  private func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  func eventEditViewController(
    _ controller: EKEventEditViewController,
    didCompleteWith action: EKEventEditViewAction
  ) {
    controller.dismiss(animated: true)
  }
}
