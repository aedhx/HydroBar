//
//  DropEffect.swift
//  HydroBariOS
//
//  La goutte qui part d'une touche de preset et tombe dans l'anneau
//  (spec § 6, point 2).
//

import SwiftUI

/// Couche d'effets posée par-dessus l'écran Aujourd'hui, sans hit testing.
/// Chaque goutte vole de `from` (le centre de la touche) à `to` (le centre de
/// l'anneau) en 0,5 s sur la courbe du site, avec une légère courbe, puis
/// éclate en quatre gouttelettes qui s'écartent de 14 pt et s'effacent en
/// 0,25 s, sur la même courbe. Les points sont dans l'espace de coordonnées `"today"`, celui de
/// cette couche.
///
/// La liste appartient à l'appelant, qui retire chaque goutte une fois son
/// animation finie (`DropEffect.lifetime`). Avec « Réduire les animations »,
/// rien ne s'affiche.
struct DropEffect: View {
    struct Drop: Identifiable {
        let id: UUID
        let from: CGPoint
        let to: CGPoint
    }

    /// Durée du vol, puis de l'éclaboussure.
    static let flight = 0.5
    static let splash = 0.25
    /// Au-delà, la goutte a fini : l'appelant peut la retirer de la liste.
    static let lifetime = flight + splash + 0.1

    let drops: [Drop]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(drops: [Drop]) {
        self.drops = drops
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if !reduceMotion {
                ForEach(drops) { drop in
                    FallingDrop(drop: drop)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Une goutte : le vol, puis l'éclaboussure à l'arrivée.
private struct FallingDrop: View {
    let drop: DropEffect.Drop
    @State private var flight = 0.0
    @State private var splash = 0.0
    /// La goutte suit la taille du texte, comme les touches d'où elle part.
    @ScaledMetric(relativeTo: .headline) private var dropSize = 18.0

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(systemName: "drop.fill")
                .font(.system(size: dropSize))
                .foregroundStyle(Brand.waterLight)
                .shadow(color: Brand.water.opacity(0.6), radius: 4)
                .scaleEffect(1 - 0.25 * flight)
                .opacity(splash > 0 ? 0 : 1)
                .modifier(FlightPath(progress: flight, from: drop.from, to: drop.to))

            ForEach(0..<4, id: \.self) { index in
                // Quatre gouttelettes en éventail vers le haut, comme une éclaboussure.
                let angle = Double.pi * (1.15 + 0.7 * Double(index) / 3)
                Circle()
                    .fill(Brand.waterLight)
                    .frame(width: 5, height: 5)
                    .position(x: drop.to.x + cos(angle) * 14 * splash,
                              y: drop.to.y + sin(angle) * 14 * splash)
                    .opacity(splash > 0 ? 1 - splash : 0)
            }
        }
        .task {
            withAnimation(Brand.uiCurve(DropEffect.flight)) { flight = 1 }
            // La goutte retirée avant l'arrivée annule l'attente : pas
            // d'éclaboussure pour une vue qui n'est plus là.
            do { try await Task.sleep(for: .seconds(DropEffect.flight)) } catch { return }
            withAnimation(Brand.uiCurve(DropEffect.splash)) { splash = 1 }
        }
    }
}

/// Position le long d'une courbe de Bézier quadratique, de `from` à `to`,
/// dont le point de contrôle est le milieu décalé de 40 pt vers l'extérieur :
/// la goutte décrit un arc léger au lieu d'une ligne droite.
private struct FlightPath: ViewModifier, Animatable {
    var progress: Double
    let from: CGPoint
    let to: CGPoint

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let side: CGFloat = from.x <= to.x ? -1 : 1
        let control = CGPoint(x: (from.x + to.x) / 2 + side * 40, y: (from.y + to.y) / 2)
        let t = CGFloat(progress), u = 1 - t
        let x = u * u * from.x + 2 * u * t * control.x + t * t * to.x
        let y = u * u * from.y + 2 * u * t * control.y + t * t * to.y
        return content.position(x: x, y: y)
    }
}
