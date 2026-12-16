import SwiftUI

@main
struct CrunchyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// L'appdelegate expose le masque d'orientations courant : c'est lui qui permet
/// au lecteur de passer en paysage plein écran puis de revenir en portrait.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        OrientationManager.shared.supportedMask
    }
}
