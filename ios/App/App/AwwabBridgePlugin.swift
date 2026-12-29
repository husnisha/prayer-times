import Foundation
import UIKit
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
        CAPPluginMethod(name: "takeLaunchAction", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "sharePicture", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "shareFile", returnType: CAPPluginReturnPromise)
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

    /// Opens the system share sheet with a picture the page has drawn. Resolves when the sheet is closed.
    @objc func sharePicture(_ call: CAPPluginCall) {
        guard let text = call.getString("data"), let data = Data(base64Encoded: text), UIImage(data: data) != nil else {
            call.reject("the picture is missing")
            return
        }
        share(data, name: call.getString("name") ?? "Awwab.png", call: call)
    }

    /// The same for any other file the page has made, such as a backup.
    @objc func shareFile(_ call: CAPPluginCall) {
        guard let text = call.getString("data"), let data = Data(base64Encoded: text), !data.isEmpty else {
            call.reject("the file is missing")
            return
        }
        share(data, name: call.getString("name") ?? "Awwab.json", call: call)
    }

    private func share(_ data: Data, name: String, call: CAPPluginCall) {
        let given = name as NSString
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(given.lastPathComponent)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            call.reject("the file could not be written")
            return
        }
        DispatchQueue.main.async { [weak self] in
            guard let controller = self?.bridge?.viewController else {
                call.reject("no screen to share from")
                return
            }
            let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            sheet.completionWithItemsHandler = { _, completed, _, _ in
                try? FileManager.default.removeItem(at: url)
                call.resolve(["completed": completed])
            }
            // On an iPad the sheet is a popover and has to point somewhere.
            if let popover = sheet.popoverPresentationController {
                popover.sourceView = controller.view
                popover.sourceRect = CGRect(x: controller.view.bounds.midX, y: controller.view.bounds.maxY - 80, width: 1, height: 1)
                popover.permittedArrowDirections = []
            }
            controller.present(sheet, animated: true)
        }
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
