import Foundation
import Security

/// What the app hands to its widgets: thirty days of prayer times, already worked out by the app
/// and already written the way the app shows them.
struct AwwabData: Codable {
    struct Day: Codable {
        var h: String        // Hijri date as text
        var t: [Double]      // six moments, seconds since 1970: fajr, sunrise, dhuhr, asr, maghrib, isha
        var s: [String]      // the same six as clock text
    }
    var v: Int
    var lang: String
    var city: String
    var names: [String]
    var days: [Day]
    var labels: [String: String]
}

/// The storage the app shares with its widgets.
enum AwwabStore {
    static let standardGroup = "group.com.husnisha.awwab"
    static let dataKey = "awwab.widget.data"

    /// App groups named in the provisioning profile inside this bundle. Builds from the App Store carry
    /// no such file; builds signed by other tools may carry a renamed group, which is why it is read.
    static func profileGroups() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let raw = try? Data(contentsOf: url),
              let text = String(data: raw, encoding: .isoLatin1),
              let start = text.range(of: "<?xml"),
              let end = text.range(of: "</plist>") else { return [] }
        let xml = String(text[start.lowerBound..<end.upperBound])
        guard let data = xml.data(using: .isoLatin1),
              let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let plist = object as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else { return [] }
        return groups
    }

    static let groupID: String? = {
        var candidates = profileGroups()
        candidates.append(standardGroup)
        for id in candidates where FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) != nil {
            return id
        }
        return nil
    }()

    static var defaults: UserDefaults? {
        guard let id = groupID else { return nil }
        return UserDefaults(suiteName: id)
    }

    /// Saves in the shared storage when the app has it, and always in the keychain as a second road:
    /// some ways of signing the app give it and its widgets a common keychain but no app group.
    static func save(json: String) -> (group: Bool, keychain: OSStatus) {
        var inGroup = false
        if let store = defaults {
            store.set(json, forKey: dataKey)
            inGroup = true
        }
        return (inGroup, AwwabKeychain.save(json))
    }

    static func load() -> AwwabData? {
        if let json = defaults?.string(forKey: dataKey), let data = decode(json) { return data }
        if let json = AwwabKeychain.load().json, let data = decode(json) { return data }
        return nil
    }

    private static func decode(_ json: String) -> AwwabData? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AwwabData.self, from: data)
    }

    /// A short code for the empty widget, so a screenshot tells which road is closed.
    static var diagnostics: String {
        "G\(groupID == nil ? 0 : 1) K\(AwwabKeychain.load().status)"
    }
}

/// The times, kept as one keychain item. They are not secret; the keychain is used only because the
/// app and its widgets can sometimes both reach it when they cannot share an app group.
enum AwwabKeychain {
    static let service = "com.husnisha.awwab.widgetdata"
    static let account = "times"

    private static var base: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func save(_ json: String) -> OSStatus {
        guard let data = json.data(using: .utf8) else { return errSecParam }
        SecItemDelete(base as CFDictionary)
        var item = base
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        return SecItemAdd(item as CFDictionary, nil)
    }

    static func load() -> (json: String?, status: OSStatus) {
        var query = base
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &found)
        if status == errSecSuccess, let data = found as? Data {
            return (String(data: data, encoding: .utf8), status)
        }
        return (nil, status)
    }

    /// The keychain group the item landed in, for the diagnostics.
    static func accessGroup() -> String {
        var query = base
        query[kSecReturnAttributes as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess,
              let attributes = found as? [String: Any] else { return "" }
        return attributes[kSecAttrAccessGroup as String] as? String ?? ""
    }
}

/// What a widget shows at one moment.
struct AwwabSnapshot {
    var hasData = false
    var rtl = true
    var city = ""
    var hijri = ""
    var names: [String] = []
    var times: [String] = []
    var nextIndex = 0
    var nextDate = Date()
    var previousDate = Date()
    var labels: [String: String] = [:]
    var note = ""            // shown small on an empty widget

    /// The five prayers among the six moments of a day; sunrise is shown but is never "the next prayer".
    static let prayerSlots = [0, 2, 3, 4, 5]

    func label(_ key: String) -> String { labels[key] ?? "" }
    var nextName: String { names.indices.contains(nextIndex) ? names[nextIndex] : "" }
    var nextTime: String { times.indices.contains(nextIndex) ? times[nextIndex] : "" }

    static var deviceIsArabic: Bool { (Locale.preferredLanguages.first ?? "ar").hasPrefix("ar") }

    static func fallbackLabels(arabic: Bool) -> [String: String] {
        arabic
            ? ["next": "الصلاة القادمة", "today": "مواقيت الصلاة", "open": "افتح أوّاب لتحديث الأوقات", "app": "أوّاب"]
            : ["next": "Next prayer", "today": "Prayer times", "open": "Open Awwab to refresh the times", "app": "Awwab"]
    }

    static func make(from data: AwwabData?, at now: Date) -> AwwabSnapshot {
        var snap = AwwabSnapshot()
        guard let data = data, data.names.count == 6 else {
            snap.rtl = deviceIsArabic
            snap.labels = fallbackLabels(arabic: deviceIsArabic)
            return snap
        }
        snap.rtl = data.lang != "en"
        snap.city = data.city
        snap.names = data.names
        snap.labels = fallbackLabels(arabic: snap.rtl).merging(data.labels) { _, new in new }
        let moment = now.timeIntervalSince1970
        var previous: Double?
        for day in data.days where day.t.count == 6 && day.s.count == 6 {
            for slot in prayerSlots {
                if day.t[slot] > moment {
                    snap.hasData = true
                    snap.hijri = day.h
                    snap.times = day.s
                    snap.nextIndex = slot
                    snap.nextDate = Date(timeIntervalSince1970: day.t[slot])
                    snap.previousDate = Date(timeIntervalSince1970: previous ?? (day.t[slot] - 3600))
                    return snap
                }
                previous = day.t[slot]
            }
        }
        return snap          // the saved days have run out: the widget asks for the app to be opened
    }

    /// The coming moments at which a widget has to change what it shows.
    static func changeDates(from data: AwwabData?, after now: Date, limit: Int) -> [Date] {
        guard let data = data else { return [] }
        let moment = now.timeIntervalSince1970
        var out: [Date] = []
        for day in data.days where day.t.count == 6 {
            for slot in prayerSlots where day.t[slot] > moment {
                out.append(Date(timeIntervalSince1970: day.t[slot]))
                if out.count >= limit { return out }
            }
        }
        return out
    }

    /// A made-up day for the widget gallery and for previews.
    static func sample(at now: Date, arabic: Bool) -> AwwabSnapshot {
        var snap = AwwabSnapshot()
        snap.hasData = true
        snap.rtl = arabic
        snap.city = arabic ? "عمّان" : "Amman"
        snap.hijri = arabic ? "2 رجب 1448" : "2 Rajab 1448"
        snap.names = arabic ? ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
                            : ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
        snap.times = ["05:59", "07:26", "12:30", "15:14", "17:38", "19:00"]
        snap.nextIndex = 4
        snap.nextDate = now.addingTimeInterval(42 * 60 + 18)
        snap.previousDate = now.addingTimeInterval(-102 * 60)
        snap.labels = fallbackLabels(arabic: arabic)
        return snap
    }
}
