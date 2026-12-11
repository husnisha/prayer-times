import Foundation
import Capacitor
import WidgetKit

/// A screen the app was asked to open from outside: a shortcut on the app icon or a link.
enum AwwabActions {
    static let didArrive = Notification.Name("AwwabActionDidArrive")
    static let known: Set<String> = ["qibla", "adhkar", "quran", "settings", "tasbih"]
    static var pending: String?

    static func deliver(_ name: String) {
        guard known.contains(name) else { return }
        pending = name
        NotificationCenter.default.post(name: didArrive, object: nil)
    }

    static func deliver(url: URL) {
        guard url.scheme == "awwab", let host = url.host else { return }
        deliver(host)
    }

    static func deliver(shortcutType: String) {
        deliver(shortcutType.components(separatedBy: ".").last ?? "")
    }
}

/// The page's door to what only native code can do: saving the times for the widgets and
/// learning which screen a shortcut asked for.
@objc(AwwabBridgePlugin)
public class AwwabBridgePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "AwwabBridgePlugin"
    public let jsName = "AwwabBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "saveWidgetData", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "takeLaunchAction", returnType: CAPPluginReturnPromise)
    ]

    override public func load() {
        NotificationCenter.default.addObserver(self, selector: #selector(actionArrived), name: AwwabActions.didArrive, object: nil)
    }

    @objc func actionArrived() {
        notifyListeners("action", data: [:])
    }

    @objc func saveWidgetData(_ call: CAPPluginCall) {
        guard let json = call.getString("json") else {
            call.reject("json is missing")
            return
        }
        let result = AwwabStore.save(json: json)
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve([
            "saved": result.group || result.keychain == errSecSuccess,
            "group": AwwabStore.groupID ?? "",
            "profileGroups": AwwabStore.profileGroups(),
            "keychain": Int(result.keychain),
            "keychainGroup": AwwabKeychain.accessGroup()
        ])
    }

    @objc func takeLaunchAction(_ call: CAPPluginCall) {
        let name = AwwabActions.pending
        AwwabActions.pending = nil
        if let name = name {
            call.resolve(["name": name])
        } else {
            call.resolve([:])
        }
    }
}
