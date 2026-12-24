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
            .onChange(of: isFelt) { if !isFelt { FeltReserve.shared.release() } }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                FeltReserve.shared.release()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                FeltReserve.shared.release()
            }
    }

    /// Un écran va s'afficher en Feutrine : son fond. Ses pièces, la première vue les demande
    /// aussitôt. Le premier écran passé, fond et pièces de l'autre apparence : le passage du
    /// jour à la nuit ne se fait presque pas attendre.
    @MainActor
    static func prepareAtLaunch() {
        guard isFeltStored else { return }
        let screen = UIScreen.main, isPlain = UIAccessibility.isDarkerSystemColorsEnabled
        let isNight = screen.traitCollection.userInterfaceStyle == .dark
        FeltMaterial.prepareWallpaper(isNight ? .night : .day, width: screen.bounds.width, isPlain: isPlain, scale: screen.scale)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard isFeltStored else { return }
            let other = isNight ? FeltPalette.day : .night
            FeltMaterial.preparePieces(other, isPlain: isPlain, scale: screen.scale)
            FeltMaterial.prepareWallpaper(other, width: screen.bounds.width, isPlain: isPlain, scale: screen.scale)
        }
    }

    @MainActor private static var isFeltStored: Bool {
        CardStyleRoot.theme(stored: UserDefaults.standard.string(forKey: AppTheme.storageKey)) == .felt
    }
}
