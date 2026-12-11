import SwiftUI
import WidgetKit

/// Lock Screen, rectangular: the next prayer, the time left and the city.
struct NextPrayerRectangularView: View {
    let snap: AwwabSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if snap.hasData {
                HStack(spacing: 4) {
                    Image(systemName: "moon.stars.fill").font(.system(size: 12, weight: .semibold))
                    Text(snap.nextName).font(.system(size: 16, weight: .bold)).lineLimit(1)
                    Text(snap.nextTime).font(.system(size: 16, weight: .bold, design: .rounded)).monospacedDigit()
                }
                .widgetAccentable()
                Text(snap.nextDate, style: .timer)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .multilineTextAlignment(.leading)
                Text(snap.city).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
            } else {
                Text(snap.label("open")).font(.system(size: 13, weight: .medium))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, snap.rtl ? .rightToLeft : .leftToRight)
    }
}

/// Lock Screen, circular: the next prayer and its time.
struct NextPrayerCircularView: View {
    let snap: AwwabSnapshot
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if snap.hasData {
                VStack(spacing: 0) {
                    Text(snap.nextName)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(snap.nextTime)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .widgetAccentable()
                }
                .padding(.horizontal, 4)
            } else {
                Image(systemName: "moon.stars.fill")
            }
        }
    }
}

/// Lock Screen, the single line above the clock.
struct NextPrayerInlineView: View {
    let snap: AwwabSnapshot
    var body: some View {
        if snap.hasData {
            Text("\(snap.nextName) \(snap.nextTime)")
        } else {
            Text(snap.label("app"))
        }
    }
}
