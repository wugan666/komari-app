import Flutter
import Security
import UIKit
import UserNotifications
import WidgetKit

/// Dart 与原生之间的两个通道：
/// - komari/push：APNs 权限与 device token、通知点击（client_uuid）、komari://node/<uuid> 链接
/// - komari/widget：把面板列表与凭据写到 App Group + 共享钥匙串，供 WidgetKit 小组件读取
final class KomariNative {
  static let shared = KomariNative()

  private var push: FlutterMethodChannel?
  private var widget: FlutterMethodChannel?
  private var deviceToken: String?
  private var pendingTap: String?
  /// 有终端会话时，进入后台申请一段后台时间（约 30 秒），短暂切走不断开
  private var terminalsOpen = false
  private var terminalTask: UIBackgroundTaskIdentifier = .invalid
  private var observingLifecycle = false

  /// TestFlight / App Store（Release）用正式环境，Debug 用开发环境
  private var environment: String {
    #if DEBUG
    return "development"
    #else
    return "production"
    #endif
  }

  private var state: [String: Any] {
    var state: [String: Any] = [
      "environment": environment,
      "bundle_id": Bundle.main.bundleIdentifier ?? "",
      "name": UIDevice.current.name,
    ]
    if let deviceToken { state["token"] = deviceToken }
    return state
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let push = FlutterMethodChannel(name: "komari/push", binaryMessenger: messenger)
    push.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "state":
        result(self.state)
      case "requestAuthorization":
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
          if granted {
            DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
          }
          DispatchQueue.main.async { result(granted) }
        }
      case "takeLaunchTap":
        var tap: [String: Any] = [:]
        if let uuid = self.pendingTap { tap["client_uuid"] = uuid }
        self.pendingTap = nil
        result(tap)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.push = push

    let terminal = FlutterMethodChannel(name: "komari/terminal", binaryMessenger: messenger)
    terminal.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      if call.method == "update", let args = call.arguments as? [String: Any] {
        self.terminalsOpen = (args["active"] as? Bool) ?? false
        if !self.terminalsOpen { self.endTerminalTask() }
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    if !observingLifecycle {
      observingLifecycle = true
      let center = NotificationCenter.default
      center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
        self?.beginTerminalTask()
      }
      center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
        self?.endTerminalTask()
      }
    }

    let widget = FlutterMethodChannel(name: "komari/widget", binaryMessenger: messenger)
    widget.setMethodCallHandler { call, result in
      if call.method == "sync", let args = call.arguments as? [String: Any] {
        WidgetSync.sync(args)
        result(true)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    self.widget = widget
  }

  func registerIfAuthorized() {
    UNUserNotificationCenter.current().getNotificationSettings { settings in
      guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
      DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
    }
  }

  func didRegister(deviceToken data: Data) {
    deviceToken = data.map { String(format: "%02x", $0) }.joined()
    push?.invokeMethod("token", arguments: state)
  }

  func handleTap(userInfo: [AnyHashable: Any]) {
    guard let uuid = userInfo["client_uuid"] as? String, !uuid.isEmpty else { return }
    deliverTap(uuid)
  }

  func handle(url: URL) {
    guard url.scheme == "komari", url.host == "node", let uuid = url.pathComponents.dropFirst().first else { return }
    deliverTap(uuid)
  }

  private func deliverTap(_ uuid: String) {
    if let push {
      push.invokeMethod("tap", arguments: ["client_uuid": uuid])
    } else {
      pendingTap = uuid
    }
  }

  // MARK: - 终端后台时间

  private func beginTerminalTask() {
    guard terminalsOpen, terminalTask == .invalid else { return }
    terminalTask = UIApplication.shared.beginBackgroundTask(withName: "terminal") { [weak self] in
      self?.endTerminalTask()
    }
  }

  private func endTerminalTask() {
    guard terminalTask != .invalid else { return }
    UIApplication.shared.endBackgroundTask(terminalTask)
    terminalTask = .invalid
  }
}

/// 写入格式与小组件里的 InstanceStore / Keychain 一致（ios/KomariWidget/Shared/Storage）
enum WidgetSync {
  private static let service = "com.wugan666.komari"

  private static var appGroup: String {
    (Bundle.main.object(forInfoDictionaryKey: "KomariAppGroup") as? String) ?? "group.com.wugan666.komari"
  }

  private static var keychainGroup: String? {
    guard let value = Bundle.main.object(forInfoDictionaryKey: "KomariKeychainGroup") as? String,
          !value.isEmpty, !value.hasPrefix("$("), !value.hasPrefix("com.")
    else { return nil }
    return value
  }

  static func sync(_ args: [String: Any]) {
    let defaults = UserDefaults(suiteName: appGroup) ?? .standard
    let previous = defaults.data(forKey: "instances.v1")
      .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [[String: Any]] } ?? []
    let instances = (args["instances"] as? [[String: Any]]) ?? []
    let list: [[String: Any]] = instances.compactMap { item in
      guard let id = item["id"] as? String, UUID(uuidString: id) != nil else { return nil }
      return [
        "id": id,
        "name": item["name"] as? String ?? "",
        "baseURL": item["baseURL"] as? String ?? "",
        "authMode": item["authMode"] as? String ?? "guest",
        "username": item["username"] as? String ?? "",
        "createdAt": Date().timeIntervalSinceReferenceDate,
      ]
    }
    if let data = try? JSONSerialization.data(withJSONObject: list) {
      defaults.set(data, forKey: "instances.v1")
    }
    defaults.set(args["selected"] as? String, forKey: "instances.selected")

    let credentials = (args["credentials"] as? [String: Any]) ?? [:]
    for item in list {
      guard let id = item["id"] as? String else { continue }
      setKeychain(credentials[id] as? String, account: "\(id).credential")
    }
    // A deleted panel's credential leaves the shared keychain too.
    let current = Set(list.compactMap { $0["id"] as? String })
    for item in previous {
      guard let id = item["id"] as? String, !current.contains(id) else { continue }
      setKeychain(nil, account: "\(id).credential")
    }
    WidgetCenter.shared.reloadAllTimelines()
  }

  private static func query(_ account: String, group: String?) -> [String: Any] {
    var query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    if let group { query[kSecAttrAccessGroup as String] = group }
    return query
  }

  private static func setKeychain(_ value: String?, account: String) {
    var groups: [String?] = [nil]
    if let group = keychainGroup { groups = [group, nil] }
    for group in groups {
      SecItemDelete(query(account, group: group) as CFDictionary)
    }
    guard let value, !value.isEmpty, let data = value.data(using: .utf8) else { return }
    for group in groups {
      var item = query(account, group: group)
      item[kSecValueData as String] = data
      item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
      if SecItemAdd(item as CFDictionary, nil) == errSecSuccess { return }
    }
  }
}
