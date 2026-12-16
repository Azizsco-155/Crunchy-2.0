import UIKit

/// Pilote l'orientation de l'application : le delegate renvoie la masque courant,
/// et le changement s'appuie sur `requestGeometryUpdate` (iOS 16+).
final class OrientationManager {
    static let shared = OrientationManager()

    /// Masque d'orientations annoncé au système.
    private(set) var supportedMask: UIInterfaceOrientationMask = .allButUpsideDown

    private init() {}

    /// Verrouille l'application en paysage (mode plein écran du lecteur).
    func lockLandscape() {
        supportedMask = .landscape
        apply(geometry: .landscape, fallback: .landscapeRight)
    }

    /// Rend la main à l'utilisateur : portrait par défaut, rotation libre ensuite.
    func unlockToPortrait() {
        supportedMask = .allButUpsideDown
        apply(geometry: .portrait, fallback: .portrait)
    }

    private func apply(geometry mask: UIInterfaceOrientationMask, fallback: UIInterfaceOrientation) {
        guard let scene = activeScene() else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { error in
            print("[Orientation] requestGeometryUpdate refusé : \(error.localizedDescription)")
        }
        // Filet de sécurité : si le système refuse la rotation, on force le gabarit.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            guard scene.effectiveGeometry.interfaceOrientation != fallback else { return }
            OrientationManager.forceOrientation(fallback)
        }
    }

    private func activeScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    }

    private static func forceOrientation(_ orientation: UIInterfaceOrientation) {
        UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows.first { $0.isKeyWindow }
        window?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
    }
}
