import SwiftUI

/// The app's colours: a night sky, gold and cream.
enum AwwabPalette {
    static let skyTop = Color(red: 0.027, green: 0.059, blue: 0.141)
    static let skyBottom = Color(red: 0.078, green: 0.161, blue: 0.310)
    static let gold = Color(red: 0.949, green: 0.776, blue: 0.427)
    static let cream = Color(red: 0.961, green: 0.933, blue: 0.863)
    static let mist = Color(red: 0.66, green: 0.72, blue: 0.84)
    static var sky: LinearGradient {
        LinearGradient(colors: [skyTop, skyBottom], startPoint: .top, endPoint: .bottom)
    }
}

/// The line every widget starts with: the crescent, the city, and the Hijri date where there is room.
struct AwwabHeader: View {
    let snap: AwwabSnapshot
    var showHijri = false
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AwwabPalette.gold)
            Text(snap.city.isEmpty ? snap.label("app") : snap.city)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AwwabPalette.cream)
                .lineLimit(1)
            Spacer(minLength: 4)
            if showHijri {
                Text(snap.hijri)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(AwwabPalette.mist)
                    .lineLimit(1)
            }
        }
    }
}

/// Shown when the app has not handed over any times yet, or the saved days have run out.
struct AwwabOpenAppNote: View {
    let snap: AwwabSnapshot
    var body: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 0)
            Text(snap.label("open"))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AwwabPalette.cream)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            if !snap.note.isEmpty {
                Text(snap.note)
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundColor(AwwabPalette.mist.opacity(0.7))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The time left until the next prayer, counted down by the system itself.
struct AwwabCountdown: View {
    let snap: AwwabSnapshot
    var size: CGFloat = 13
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "hourglass")
                .font(.system(size: size - 2, weight: .medium))
            Text(snap.nextDate, style: .timer)
                .font(.system(size: size, weight: .medium, design: .rounded))
                .monospacedDigit()
                .multilineTextAlignment(.leading)
        }
        .foregroundColor(AwwabPalette.cream.opacity(0.88))
    }
}

/// Small widget: the next prayer.
struct NextPrayerSmallView: View {
    let snap: AwwabSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            AwwabHeader(snap: snap)
            if snap.hasData {
                Spacer(minLength: 2)
                Text(snap.label("next"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(AwwabPalette.mist)
                Text(snap.nextName)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(AwwabPalette.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(snap.nextTime)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(AwwabPalette.gold)
                Spacer(minLength: 2)
                AwwabCountdown(snap: snap)
            } else {
                AwwabOpenAppNote(snap: snap)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, snap.rtl ? .rightToLeft : .leftToRight)
    }
}

/// One prayer in the row of six.
struct PrayerChip: View {
    let name: String
    let time: String
    let isNext: Bool
    var body: some View {
        VStack(spacing: 3) {
            Text(name)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(time)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundColor(isNext ? AwwabPalette.skyTop : AwwabPalette.cream)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 2)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isNext ? AwwabPalette.gold : Color.white.opacity(0.08))
        )
    }
}

/// Medium widget: the next prayer and the six times of the day.
struct DayTimesMediumView: View {
    let snap: AwwabSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AwwabHeader(snap: snap, showHijri: true)
            if snap.hasData {
                Spacer(minLength: 4)
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(snap.nextName)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AwwabPalette.cream)
                        .lineLimit(1)
                    Text(snap.nextTime)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(AwwabPalette.gold)
                    Spacer(minLength: 4)
                    AwwabCountdown(snap: snap, size: 15)
                        .frame(width: 104, alignment: .trailing)
                }
                Spacer(minLength: 6)
                HStack(spacing: 5) {
                    ForEach(0..<6, id: \.self) { index in
                        PrayerChip(name: snap.names[index], time: snap.times[index], isNext: index == snap.nextIndex)
                    }
                }
            } else {
                AwwabOpenAppNote(snap: snap)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, snap.rtl ? .rightToLeft : .leftToRight)
    }
}

/// One line of the large widget's list.
struct PrayerRow: View {
    let name: String
    let time: String
    let isNext: Bool
    var body: some View {
        HStack {
            Text(name)
                .font(.system(size: 16, weight: isNext ? .bold : .medium))
            Spacer()
            Text(time)
                .font(.system(size: 16, weight: isNext ? .bold : .semibold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundColor(isNext ? AwwabPalette.skyTop : AwwabPalette.cream)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isNext ? AwwabPalette.gold : Color.white.opacity(0.06))
        )
    }
}

/// Large widget: the next prayer on top, then the day as a list.
struct DayTimesLargeView: View {
    let snap: AwwabSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AwwabHeader(snap: snap, showHijri: true)
            if snap.hasData {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(snap.label("next"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(AwwabPalette.mist)
                        Text(snap.nextName)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(AwwabPalette.cream)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(snap.nextTime)
                            .font(.system(size: 32, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(AwwabPalette.gold)
                        AwwabCountdown(snap: snap, size: 15)
                            .frame(width: 112, alignment: .trailing)
                    }
                }
                .padding(.vertical, 10)
                VStack(spacing: 5) {
                    ForEach(0..<6, id: \.self) { index in
                        PrayerRow(name: snap.names[index], time: snap.times[index], isNext: index == snap.nextIndex)
                    }
                }
            } else {
                AwwabOpenAppNote(snap: snap)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .environment(\.layoutDirection, snap.rtl ? .rightToLeft : .leftToRight)
    }
}
