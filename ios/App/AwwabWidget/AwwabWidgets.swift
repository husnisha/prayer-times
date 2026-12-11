import SwiftUI
import WidgetKit

struct AwwabEntry: TimelineEntry {
    let date: Date
    let snap: AwwabSnapshot
}

/// Reads the times the app saved and lays out one entry for now and one for each coming prayer.
struct AwwabProvider: TimelineProvider {
    func placeholder(in context: Context) -> AwwabEntry {
        AwwabEntry(date: Date(), snap: .sample(at: Date(), arabic: AwwabSnapshot.deviceIsArabic))
    }

    func getSnapshot(in context: Context, completion: @escaping (AwwabEntry) -> Void) {
        let now = Date()
        let data = AwwabStore.load()
        if data == nil && context.isPreview {
            completion(AwwabEntry(date: now, snap: .sample(at: now, arabic: AwwabSnapshot.deviceIsArabic)))
        } else {
            completion(AwwabEntry(date: now, snap: .make(from: data, at: now)))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AwwabEntry>) -> Void) {
        let now = Date()
        let data = AwwabStore.load()
        let changes = AwwabSnapshot.changeDates(from: data, after: now, limit: 12)
        var first = AwwabSnapshot.make(from: data, at: now)
        if !first.hasData { first.note = AwwabStore.diagnostics }
        var entries = [AwwabEntry(date: now, snap: first)]
        for change in changes {
            // One second on, so the entry that starts at a prayer already points at the one after it.
            entries.append(AwwabEntry(date: change, snap: .make(from: data, at: change.addingTimeInterval(1))))
        }
        let refresh = changes.last ?? now.addingTimeInterval(30 * 60)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

/// One widget in every size, so a widget on the Home Screen can be resized from its own menu.
struct PrayerTimesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AwwabEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                NextPrayerRectangularView(snap: entry.snap).containerBackground(for: .widget) { Color.clear }
            case .accessoryCircular:
                NextPrayerCircularView(snap: entry.snap).containerBackground(for: .widget) { Color.clear }
            case .accessoryInline:
                NextPrayerInlineView(snap: entry.snap).containerBackground(for: .widget) { Color.clear }
            case .systemMedium:
                DayTimesMediumView(snap: entry.snap).containerBackground(for: .widget) { AwwabPalette.sky }
            case .systemLarge:
                DayTimesLargeView(snap: entry.snap).containerBackground(for: .widget) { AwwabPalette.sky }
            default:
                NextPrayerSmallView(snap: entry.snap).containerBackground(for: .widget) { AwwabPalette.sky }
            }
        }
        .widgetURL(URL(string: "awwab://home"))
    }
}

struct PrayerTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AwwabPrayerTimes", provider: AwwabProvider()) { entry in
            PrayerTimesWidgetView(entry: entry)
        }
        .configurationDisplayName(AwwabSnapshot.deviceIsArabic ? "مواقيت الصلاة" : "Prayer times")
        .description(AwwabSnapshot.deviceIsArabic ? "الصلاة القادمة والمدة الباقية، وفي المقاسين الأكبر أوقات اليوم كلها." : "The next prayer and the time left; the two larger sizes add all of today's times.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

@main
struct AwwabWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrayerTimesWidget()
    }
}
