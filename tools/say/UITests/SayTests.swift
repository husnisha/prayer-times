import XCTest
// Touches "نطق الكلمة" as a finger does, in Safari and inside the app, and prints what the player did.
final class SayTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func allow() {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            let a = sb.alerts.firstMatch
            if !a.waitForExistence(timeout: 2) { return }
            let n = a.buttons.count; a.buttons.element(boundBy: n > 1 ? 1 : 0).tap()
        }
    }
    func run(_ app: XCUIApplication, _ name: String) {
        allow()
        let b = app.buttons["نطق الكلمة"].firstMatch
        guard b.waitForExistence(timeout: 90) else { print("SAY \(name): no button"); shot(name + "-nobutton"); return }
        sleep(2)
        for i in 1...3 {
            b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            usleep(700_000); if i == 1 { shot(name) }
            sleep(7)
            let l = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'SAYLOG'")).firstMatch
            print("SAY \(name) touch \(i): \(l.waitForExistence(timeout: 5) ? l.label : "no log")")
        }
    }
    func shot(_ n: String) {
        let p = ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(p)/say-\(n).png"))
    }
    func safari(_ page: String) {
        XCUIDevice.shared.system.open(URL(string: "http://127.0.0.1:8124/\(page).html")!)
        let s = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"); _ = s.wait(for: .runningForeground, timeout: 40)
        run(s, "safari-" + page); s.terminate()
    }
    func test1Old() { safari("old") }
    func test2New() { safari("new") }
    func test3App() { let a = XCUIApplication(bundleIdentifier: "com.husnisha.awwab"); a.launch(); run(a, "app-new"); a.terminate() }
    func test4AppOld() { let a = XCUIApplication(bundleIdentifier: "com.husnisha.awwab.old"); a.launch(); run(a, "app-old"); a.terminate() }
}
