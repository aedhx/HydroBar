//
//  FeltReserveKeeper.swift
//  HydroBariOS
//
//  La réserve d'images de la Feutrine et la vie de l'app : préparée dès le
//  lancement, rendue sur alerte mémoire, quand on quitte l'app et quand on
//  revient au Verre. Ce qui est à l'écran y reste : au retour, pas d'éclair.
//

import SwiftUI

/// À poser une fois, à la racine, sous `CardStyleRoot`.
struct FeltReserveKeeper: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        content
            .onChange(of: isFelt) { if isFelt { Self.prepareOtherLook() } else { FeltReserve.shared.release() } }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                FeltReserve.shared.release()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                FeltReserve.shared.release()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in Self.prepareOtherLook() }
    }

    /// Un écran va s'afficher en Feutrine : son fond. Ses pièces, la première vue les demande
    /// aussitôt.
    @MainActor
    static func prepareAtLaunch() {
        guard isFeltStored else { return }
        let screen = UIScreen.main, isPlain = UIAccessibility.isDarkerSystemColorsEnabled
        let isNight = screen.traitCollection.userInterfaceStyle == .dark
        FeltMaterial.prepareWallpaper(isNight ? .night : .day, width: screen.bounds.width, isPlain: isPlain, scale: screen.scale)
    }

    /// L'écran affiché, au lancement comme au retour : le fond et les pièces de l'autre apparence. Le
    /// passage du jour à la nuit ne se fait presque pas attendre. App partie entre-temps : rien, la
    /// réserve vient d'être rendue ; le retour redemande.
    @MainActor
    private static func prepareOtherLook() {
        later?.cancel()
        later = Task { @MainActor in
            guard (try? await Task.sleep(for: .seconds(3))) != nil,
                  isFeltStored, UIApplication.shared.applicationState == .active else { return }
            let screen = UIScreen.main, isPlain = UIAccessibility.isDarkerSystemColorsEnabled
            let other = screen.traitCollection.userInterfaceStyle == .dark ? FeltPalette.day : .night
            FeltMaterial.preparePieces(other, isPlain: isPlain, scale: screen.scale)
            FeltMaterial.prepareWallpaper(other, width: screen.bounds.width, isPlain: isPlain, scale: screen.scale)
        }
    }

    @MainActor private static var later: Task<Void, Never>?

    @MainActor private static var isFeltStored: Bool {
        CardStyleRoot.theme(stored: UserDefaults.standard.string(forKey: AppTheme.storageKey)) == .felt
    }
}
