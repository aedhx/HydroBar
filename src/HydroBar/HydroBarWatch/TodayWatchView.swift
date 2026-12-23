//
//  TodayWatchView.swift
//  HydroBarWatch
//
//  L'écran Aujourd'hui (spec Apple Watch § 4.1) : `TodayFace` branché à la
//  file des gestes, à la couronne et aux vibrations.
//

import SwiftUI
import WatchKit

struct TodayWatchView: View {
    @ObservedObject private var store = WatchStore.shared
    @Environment(\.isLuminanceReduced) private var isDimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @ScaledMetric(relativeTo: .title3) private var keySize = TodayFaceSizes.key
    @ScaledMetric(relativeTo: .body) private var totalSize = TodayFaceSizes.total
    @State private var pick = WatchPick()
    /// La dernière prise notée ici, tant qu'elle peut s'annuler.
    @State private var lastAdded: UUID?
    @FocusState private var hasCrown: Bool

    var body: some View {
        // À la minute : passé minuit, le total repart de zéro sans rouvrir l'app.
        TimelineView(.everyMinute) { context in
            switch store.status {
            case .noState:
                Text("Open HydroBar on your iPhone to begin.", comment: "Watch: nothing received from the iPhone yet")
                    .font(BrandFonts.text(16, weight: .medium, relativeTo: .body))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .padding()
            case .unreadable:
                face(nil)
            case .ready:
                today(at: context.date)
            }
        }
    }

    @ViewBuilder
    private func today(at date: Date) -> some View {
        if let snapshot = store.snapshot(at: date) {
            face(snapshot)
                .focusable()
                .focusEffectDisabled()
                .focused($hasCrown)
                .digitalCrownRotation(detent: Binding { pick.index(in: snapshot) } set: { pick.turn(to: $0, in: snapshot) },
                                      from: 0, through: pick.choices(in: snapshot).count - 1, by: 1, sensitivity: .low)
                .onAppear { hasCrown = true }
                // Un nouvel ajout relance le délai.
                .task(id: lastAdded) {
                    guard lastAdded != nil else { return }
                    do {
                        try await Task.sleep(for: .seconds(UndoPlateTiming.duration(voiceOverRunning: isVoiceOverOn)))
                    } catch { return }
                    lastAdded = nil
                }
        }
    }

    private func face(_ snapshot: HydrationSnapshot?) -> some View {
        TodayFace(snapshot: snapshot, sizes: TodayFaceSizes(key: keySize, total: totalSize), isDimmed: isDimmed,
                  undo: lastAdded.map { drink in { undo(drink) } }) { snapshot, size in
            let key = pick.key(in: snapshot)
            AddKey(key: key, unit: snapshot.displayUnit, size: size) {
                add(key, unit: snapshot.displayUnit)
            } turn: { step in
                pick.turn(to: pick.index(in: snapshot) + step, in: snapshot)
            }
        }
        .ignoresSafeArea(edges: [.horizontal, .bottom])
    }

    // MARK: - Gestes

    /// L'eau ne bouge qu'ici : un état reçu ou une annulation change le niveau d'un coup.
    private func add(_ key: SnapshotPreset, unit: AppUnit) {
        let now = Date()
        let before = store.snapshot(at: now)
        withAnimation(reduceMotion ? nil : Brand.springy) {
            guard let drink = store.add(ml: key.ml, drinkID: key.isWater ? nil : key.drinkID) else { return }
            lastAdded = drink
            let reachesGoal = before.flatMap { before in
                store.snapshot(at: now).map { WatchAmounts.reachesGoal(from: before, to: $0) }
            } ?? false
            WKInterfaceDevice.current().play(reachesGoal ? .notification : .success)
            AccessibilityNotification.Announcement(
                String(format: String(localized: "Added: %@", comment: "VoiceOver announcement after adding a drink; %@ is the amount and the drink"),
                       WatchText.key(key, unit: unit))).post()
        }
    }

    private func undo(_ drink: UUID) {
        lastAdded = nil
        store.remove(drink)
    }
}
