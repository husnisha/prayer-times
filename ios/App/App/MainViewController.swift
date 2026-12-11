import UIKit
import Capacitor

/// The web view's controller, with the app's own bridge added to Capacitor's plugins.
class MainViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(AwwabBridgePlugin())
    }
}
