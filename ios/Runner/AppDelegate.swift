import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let reminderChannelName = "com.planner.student_planner/reminders"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ReminderBridge") {
      let channel = FlutterMethodChannel(
        name: reminderChannelName,
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler(handleReminderMethodCall)
    }
  }

  private func handleReminderMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    switch call.method {
    case "scheduleReminder":
      guard let args = call.arguments as? [String: Any],
            let id = args["id"] as? Int,
            let triggerMillis = args["triggerAtMillis"] as? NSNumber else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing id or triggerAtMillis", details: nil))
        return
      }
      let title = (args["title"] as? String) ?? "Student Planner Reminder"
      let body = (args["body"] as? String) ?? ""
      let seconds = max(1.0, (triggerMillis.doubleValue - Date().timeIntervalSince1970 * 1000.0) / 1000.0)

      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      content.sound = .default

      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
      let request = UNNotificationRequest(identifier: "reminder_\(id)", content: content, trigger: trigger)
      center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
        guard granted else {
          result(false)
          return
        }
        center.add(request) { error in
          result(error == nil)
        }
      }
    case "cancelReminder":
      guard let args = call.arguments as? [String: Any],
            let id = args["id"] as? Int else {
        result(FlutterError(code: "INVALID_ARGS", message: "Missing reminder id", details: nil))
        return
      }
      center.removePendingNotificationRequests(withIdentifiers: ["reminder_\(id)"])
      result(true)
    case "getPendingCount":
      center.getPendingNotificationRequests { requests in
        result(requests.count)
      }
    case "hasNotificationPermission":
      center.getNotificationSettings { settings in
        result(settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
