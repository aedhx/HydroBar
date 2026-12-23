//
//  TodayFace.swift
//  HydroBarWatch
//
//  Le dessin de l'écran Aujourd'hui (spec Apple Watch § 4.1) : l'anneau, la
//  ligne du total et la touche. Rien de la montre ici (couronne, vibration) :
//  il reçoit ses valeurs et se rend aussi sur le Mac. Branché par
//  `TodayWatchView`.
//

import SwiftUI

/// Tailles de texte, texte dynamique compris.
struct TodayFaceSizes {
    static let key: CGFloat = 21
    static let total: CGFloat = 15

    var key = Self.key
    var total = Self.total
}

struct TodayFace<Key: View>: View {
    /// `nil` : rien ne se lit encore ; l'anneau vide, sans chiffre ni touche.
    let snapshot: HydrationSnapshot?
    let sizes: TodayFaceSizes
    /// Écran toujours allumé : l'anneau et le total seulement.
    let isDimmed: Bool
    /// `nil` : rien à annuler, la ligne montre le total.
    let undo: (() -> Void)?
    /// La touche, à la taille de texte donnée.
    @ViewBuilder let key: (HydrationSnapshot, CGFloat) -> Key

    private var ring: RingColors { RingColors(RingTheme(storedValue: snapshot?.ringTheme)) }
    private var progress: Double { snapshot?.rawProgress ?? 0 }
    private var isGoalReached: Bool { GoalReach.isReached(ratio: progress) }

    var body: some View {
        GeometryReader { proxy in
            // Le texte grandit avec les réglages, l'anneau garde la moitié de la hauteur.
            let keyHeight = min(max(sizes.key * 1.95, 40), proxy.size.height * 0.29)
            let lineHeight = min(max(sizes.total * 1.7, 26), proxy.size.height * 0.18)
            VStack(spacing: 0) {
                waterRing
                line(height: lineHeight)
                    .frame(height: lineHeight)
                    .padding(.top, 4)
                    // « Annuler » et la touche font le contraire l'un de l'autre.
                    .padding(.bottom, UndoTarget.gap)
                // Sa place reste prise sans elle : l'anneau ne saute pas.
                Color.clear
                    .frame(height: keyHeight)
                    .overlay {
                        if let snapshot, !isDimmed { key(snapshot, min(sizes.key, keyHeight * 0.6)) }
                    }
            }
        }
        // De quoi rester à l'écart des coins ronds de l'écran.
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .background { tint }
        .environment(\.ringColors, ring)
        .transaction { if isDimmed { $0.animation = nil } }
    }

    // MARK: - Pièces

    @ViewBuilder
    private var waterRing: some View {
        let state = WaterRingState(progress: progress, paceFraction: nil, tiltRadians: 0, wavePhase: 0.9,
                                   isGoalReached: isGoalReached, bubbles: false)
        if let snapshot {
            // Le ressort dépasse un instant sa cible ; le pourcentage, non.
            WaterRingView(state: state, accessibilityLabel: WatchText.summary(snapshot), percentBounds: -.infinity...progress)
        } else {
            WaterRingView(state: state, percentText: "", accessibilityLabel: "HydroBar")
        }
    }

    @ViewBuilder
    private func line(height: CGFloat) -> some View {
        let size = min(sizes.total, height * 0.68)
        if let undo, !isDimmed {
            Button(action: undo) {
                Text("Undo", comment: "Watch: takes back the drink just added; shown for 5 seconds")
                    .font(BrandFonts.text(fixed: size, weight: .semibold))
                    .foregroundStyle(Brand.labelOnDark)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, 14)
                    .frame(maxHeight: .infinity)
                    .background(Capsule().fill(Brand.glassControl))
                    .contentShape(UndoTarget())
            }
            .buttonStyle(PressableStyle())
        } else if let snapshot {
            Text(verbatim: WatchText.total(snapshot))
                .font(BrandFonts.text(fixed: size, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark2)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxHeight: .infinity)
                // L'anneau le dit déjà.
                .accessibilityHidden(true)
        } else {
            Color.clear
        }
    }

    /// Le noir de l'écran, teinté du haut par l'anneau.
    private var tint: some View {
        ZStack {
            Color.black
            if !isDimmed {
                LinearGradient(colors: [(isGoalReached ? ring.goal : ring.water).opacity(0.32), .clear],
                               startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.6))
            }
        }
        .ignoresSafeArea()
    }
}

/// La zone d'« Annuler » : plus large que sa capsule vers le haut et les côtés,
/// jamais vers la touche d'ajout, à `gap` dessous.
private struct UndoTarget: Shape {
    static let gap: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX - 10, y: rect.minY - 10, width: rect.width + 20, height: rect.height + 10))
    }
}

/// Les textes communs aux écrans de la montre.
enum WatchText {
    /// « 120 / 200 cl » : l'unité une seule fois, faute de place.
    static func total(_ snapshot: HydrationSnapshot) -> String {
        let unit = snapshot.displayUnit
        return "\(unit.formattedNumber(ml: snapshot.currentMl)) / \(unit.format(ml: snapshot.targetMl))"
    }

    static func summary(_ snapshot: HydrationSnapshot) -> String {
        let unit = snapshot.displayUnit
        // `Int` fait 32 bits sur les montres d'avant la Series 9, « %lld » en lit 64.
        return String(format: String(localized: "Hydration: %lld percent, %@ of %@", comment: "VoiceOver description of the progress ring"),
                      Int64(ProgressPercent.whole(snapshot.rawProgress)), unit.format(ml: snapshot.currentMl), unit.format(ml: snapshot.targetMl))
    }

    /// « 25 cl · Eau ».
    static func key(_ key: SnapshotPreset, unit: AppUnit) -> String { drink(ml: key.ml, name: key.name, unit: unit) }

    static func drink(_ drink: WatchDrink, unit: AppUnit) -> String { self.drink(ml: drink.ml, name: drink.name, unit: unit) }

    private static func drink(ml: Double, name: String, unit: AppUnit) -> String {
        String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
               unit.format(ml: ml), drinkName(name))
    }

    /// L'eau arrive sans nom ; les autres boissons, déjà traduites par l'iPhone.
    static func drinkName(_ name: String) -> String {
        name.isEmpty ? String(localized: "Water", comment: "Drink type") : name
    }
}

extension DrinkRow {
    init(key: SnapshotPreset, unit: AppUnit, size: CGFloat) {
        self.init(symbol: key.symbol, tintHex: key.tintHex, name: WatchText.drinkName(key.name),
                  amount: unit.format(ml: key.ml), size: size)
    }

    init(drink: WatchDrink, unit: AppUnit, isWaiting: Bool, size: CGFloat) {
        self.init(symbol: drink.symbol, tintHex: drink.tintHex, name: WatchText.drinkName(drink.name),
                  amount: unit.format(ml: drink.ml), time: drink.date.formatted(date: .omitted, time: .shortened),
                  isWaiting: isWaiting, size: size)
    }
}

extension Text {
    static var emptyLog: Text {
        Text("Nothing logged today. Tap + to begin.", comment: "Watch: empty state of today's log; + is the add key of the main screen")
    }

    static var noKeys: Text {
        Text("No keys yet. Add some in HydroBar on your iPhone: “Edit Today”.",
             comment: "Watch: the app has no keys; the quoted text is the iPhone button Edit Today, word for word")
    }
}
