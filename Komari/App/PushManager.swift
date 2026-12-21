import UIKit
import UserNotifications

/// APNs：申请权限、拿到 device token 后登记到所有管理员实例（admin:registerPushDevice），处理通知点击跳转。
final class PushManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = PushManager()

    private(set) var deviceToken: String?
    private(set) var lastError: String?
    private weak var model: AppModel?

    /// TestFlight / App Store 构建（Release）用正式环境，Debug 用开发环境。
    private var environment: String {
        #if DEBUG
        return "development"
        #else
        return "production"
        #endif
    }

    func attach(_ model: AppModel) {
        self.model = model
    }

    func registerIfAuthorized() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            DispatchQueue.main.async { UIApplication.shared.registerForRemoteNotifications() }
        }
    }

    /// 申请通知权限并注册远程推送；返回是否已授权。
    @discardableResult
    func requestAuthorization() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted {
            await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }
        }
        return granted
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    func didRegister(deviceToken data: Data) {
        deviceToken = data.map { String(format: "%02x", $0) }.joined()
        lastError = nil
        Task { await registerWithInstances() }
    }

    func didFailToRegister(_ error: Error) {
        lastError = error.localizedDescription
    }

    /// 向每个管理员实例登记本机（未签名构建拿不到 token，直接跳过）。
    func registerWithInstances() async {
        guard let token = deviceToken else { return }
        let name = await MainActor.run { UIDevice.current.name }
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        for instance in InstanceStore.load() where instance.isAdmin {
            let client = InstanceStore.client(for: instance)
            guard client.credential != nil else { continue }
            _ = try? await client.callJSON("admin:registerPushDevice", [
                "token": token,
                "name": name,
                "environment": environment,
                "bundle_id": bundleID,
            ])
        }
    }

    func unregister(from instance: Instance) async {
        guard let token = deviceToken, instance.isAdmin else { return }
        _ = try? await InstanceStore.client(for: instance).callJSON("admin:unregisterPushDevice", ["token": token])
    }

    // MARK: UNUserNotificationCenterDelegate

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let uuid = response.notification.request.content.userInfo["client_uuid"] as? String
        DispatchQueue.main.async { [weak self] in
            if let uuid, !uuid.isEmpty { self?.model?.pendingNodeUUID = uuid }
            completionHandler()
        }
    }
}
