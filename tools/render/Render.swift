import SwiftUI
import AppKit

/// Draws the Home Screen widgets to PNG files on a Mac, so their look can be checked without an iPhone.
/// Built and run by the workflow; it is not part of the app.
@main
struct Render {
    @MainActor
    static func main() {
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
        let now = Date()
        for lang in ["ar", "en"] {
            let snap = AwwabSnapshot.sample(at: now, arabic: lang == "ar")
            save(card(NextPrayerSmallView(snap: snap), width: 170, height: 170), "\(out)/widget-small-\(lang).png")
            save(card(DayTimesMediumView(snap: snap), width: 364, height: 170), "\(out)/widget-medium-\(lang).png")
            save(card(DayTimesLargeView(snap: snap), width: 364, height: 382), "\(out)/widget-large-\(lang).png")
        }
        var empty = AwwabSnapshot.make(from: nil, at: now)
        empty.rtl = true
        empty.labels = AwwabSnapshot.fallbackLabels(arabic: true)
        empty.note = "G0 K-25300"
        save(card(NextPrayerSmallView(snap: empty), width: 170, height: 170), "\(out)/widget-small-empty.png")
    }

    /// The system gives a widget its margins and rounded shape; here they are drawn by hand.
    @MainActor
    static func card<V: View>(_ view: V, width: CGFloat, height: CGFloat) -> some View {
        view
            .padding(16)
            .frame(width: width, height: height)
            .background(AwwabPalette.sky)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(12)
            .background(Color(red: 0.16, green: 0.17, blue: 0.20))
            .environment(\.colorScheme, .dark)
    }

    @MainActor
    static func save<V: View>(_ view: V, _ path: String) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            print("could not draw \(path)")
            return
        }
        do {
            try png.write(to: URL(fileURLWithPath: path))
            print("wrote \(path)")
        } catch {
            print("could not write \(path): \(error)")
        }
    }
}
