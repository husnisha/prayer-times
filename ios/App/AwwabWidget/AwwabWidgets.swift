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
        var entries = [AwwabEntry(date: now, snap: .make(from: data, at: now))]
        for change in changes {
            // One second on, so the entry that starts at a prayer already points at the one after it.
            entries.append(AwwabEntry(date: change, snap: .make(from: data, at: change.addingTimeInterval(1))))
        }
        let refresh = changes.last ?? now.addingTimeInterval(30 * 60)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

struct NextPrayerWidgetView: View {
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
            default:
                NextPrayerSmallView(snap: entry.snap).containerBackground(for: .widget) { AwwabPalette.sky }
            }
        }
        .widgetURL(URL(string: "awwab://home"))
    }
}

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AwwabNextPrayer", provider: AwwabProvider()) { entry in
            NextPrayerWidgetView(entry: entry)
        }
        .configurationDisplayName(AwwabSnapshot.deviceIsArabic ? "الصلاة القادمة" : "Next prayer")
        .description(AwwabSnapshot.deviceIsArabic ? "اسم الصلاة القادمة ووقتها والمدة الباقية." : "The next prayer, its time and the time left.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

struct DayTimesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: AwwabEntry

    var body: some View {
        Group {
            if family == .systemLarge {
                DayTimesLargeView(snap: entry.snap)
            } else {
                DayTimesMediumView(snap: entry.snap)
            }
        }
        .containerBackground(for: .widget) { AwwabPalette.sky }
        .widgetURL(URL(string: "awwab://home"))
    }
}

struct DayTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AwwabDayTimes", provider: AwwabProvider()) { entry in
            DayTimesWidgetView(entry: entry)
        }
        .configurationDisplayName(AwwabSnapshot.deviceIsArabic ? "مواقيت اليوم" : "Today's prayer times")
        .description(AwwabSnapshot.deviceIsArabic ? "أوقات الصلاة لليوم مع الصلاة القادمة والتاريخ الهجري." : "Today's prayer times with the next prayer and the Hijri date.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct AwwabWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        DayTimesWidget()
    }
}
