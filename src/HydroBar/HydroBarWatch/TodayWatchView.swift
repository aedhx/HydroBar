//
//  TodayWatchView.swift
//  HydroBarWatch
//
//  L'écran Aujourd'hui (spec Apple Watch § 4.1) : `TodayFace` branché à la
//  file des gestes, à la couronne et aux vibrations. Il ouvre Boissons et
//  Journal, et tous les ajouts et retraits passent par lui.
//

import SwiftUI
import WatchKit

struct TodayWatchView: View {
    private enum Sheet: Identifiable {
        case drinks, log
        var id: Self { self }
    }

    /// Un verre choisi dans Boissons, déjà noté : l'anneau attend que la
    /// feuille soit refermée pour monter.
    private struct Covered {
        let before: HydrationSnapshot?
        let drink: UUID
        let announcement: String
    }

    @ObservedObject private var store = WatchStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isDimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @ScaledMetric(relativeTo: .title3) private var keySize = TodayFaceSizes.key
    @ScaledMetric(relativeTo: .body) private var totalSize = TodayFaceSizes.total
    @ScaledMetric(relativeTo: .body) private var welcomeSize = WelcomeWatchView.textSize
    @State private var pick = WatchPick()
    @State private var lastAdded: WatchUndo?
    @State private var sheet: Sheet?
    @State private var covered: Covered?
    @FocusState private var hasCrown: Bool

    var body: some View {
        NavigationStack {
            // À la minute : passé minuit, le total repart de zéro sans rouvrir l'app.
            TimelineView(.everyMinute) { context in
                Group {
                    switch store.status {
                    case .noState:
                        WelcomeWatchView(size: welcomeSize)
                    case .unreadable:
                        face(nil)
                    case .ready:
                        today(at: context.date)
                    }
                }
                // Poignet baissé, écran toujours allumé : une longue absence se
                // voit avant que la touche revienne.
                .onChange(of: context.date) {
                    if scenePhase != .active { screenChanged(isActive: false) }
                }
            }
        }
        .sheet(item: $sheet, onDismiss: sheetClosed) { sheet in
            switch sheet {
            case .drinks: DrinksWatchView(snapshot: store.snapshot(at: Date()), pick: add(fromDrinks:))
            case .log: LogWatchView(remove: remove)
            }
        }
        .onChange(of: scenePhase) { _, phase in screenChanged(isActive: phase == .active) }
        .onChange(of: store.undoLater, initial: true) {
            if scenePhase == .active { offerUndoLater() }
        }
        // Un tap sur la complication : la touche d'ajout, pas la feuille restée ouverte.
        .onOpenURL { _ in sheet = nil }
    }

    @ViewBuilder
    private func today(at date: Date) -> some View {
        if let snapshot = covered?.before ?? store.snapshot(at: date) {
            face(snapshot)
                .focusable()
                .focusEffectDisabled()
                .focused($hasCrown)
                .digitalCrownRotation(detent: Binding { pick.index(in: snapshot) } set: { pick.turn(to: $0, in: snapshot) },
                                      from: 0, through: pick.choices(in: snapshot).count - 1, by: 1, sensitivity: .low,
                                      onChange: { _ in pick.crownTurned(in: snapshot) }, onIdle: { pick.crownRested() })
                .onAppear { hasCrown = true }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        opener(.drinks, symbol: "cup.and.saucer.fill",
                               label: Text("Drinks", comment: "Watch: title of the list of the app's keys, and VoiceOver label of its button"))
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        opener(.log, symbol: "list.bullet",
                               label: Text("Today's Log", comment: "Watch: title of the list of today's drinks, and VoiceOver label of its button"))
                    }
                }
                // Une heure limite : relancé au retour d'une feuille, il n'attend que le reste.
                .task(id: lastAdded) {
                    guard let deadline = lastAdded?.deadline else { return }
                    do {
                        try await Task.sleep(until: deadline, clock: .continuous)
                    } catch { return }
                    lastAdded = nil
                }
        }
    }

    /// Écran toujours allumé : invisible, sa place gardée.
    private func opener(_ target: Sheet, symbol: String, label: Text) -> some View {
        Button { sheet = target } label: {
            Label { label } icon: { Image(systemName: symbol) }
        }
        .opacity(isDimmed ? 0 : 1)
        .allowsHitTesting(!isDimmed)
    }

    private func face(_ snapshot: HydrationSnapshot?) -> some View {
        TodayFace(snapshot: snapshot, sizes: TodayFaceSizes(key: keySize, total: totalSize), isDimmed: isDimmed,
                  undo: undoableDrink.map { drink in { remove(drink) } }) { snapshot, size in
            let key = pick.key(in: snapshot)
            AddKey(key: key, unit: snapshot.displayUnit, size: size, takesHandGesture: canAdd) {
                add(key)
            } turn: { step in
                pick.turn(to: pick.index(in: snapshot) + step, in: snapshot)
            }
            .allowsHitTesting(canAdd)
        }
        .ignoresSafeArea(edges: [.horizontal, .bottom])
    }

    /// La touche se voit, et sa quantité ne changera plus. Une feuille ouverte la cache.
    private var canAdd: Bool { sheet == nil && !pick.isAway }

    private var undoableDrink: UUID? {
        guard let lastAdded, let ledger = store.ledger, lastAdded.isOffered(at: .now, by: ledger) else { return nil }
        return lastAdded.drink
    }

    // MARK: - Écran et feuilles

    private func screenChanged(isActive: Bool) {
        pick.screenChanged(isActive: isActive, at: Date(), calendar: .current)
        if isActive, sheet == nil { hasCrown = true }
        if isActive { offerUndoLater() } else { uncover() }
    }

    /// La feuille a pris la couronne : `onAppear` ne revient pas pour l'écran
    /// resté dessous.
    private func sheetClosed() {
        pick.crownRested()
        hasCrown = true
        uncover(announcedAfter: .seconds(2))
        offerUndoLater()
    }

    /// L'anneau monte jusqu'au verre choisi dans Boissons.
    /// - Parameter delay: une feuille refermée rend VoiceOver au bouton qui l'a
    ///   ouverte, et le relit jusqu'à 1,7 s après : dit plus tôt, l'ajout serait coupé.
    private func uncover(announcedAfter delay: Duration = .zero) {
        guard let covered else { return }
        withAnimation(reduceMotion ? nil : Brand.springy) {
            self.covered = nil
            offerUndo(covered.drink)
        }
        Task {
            try? await Task.sleep(for: delay)
            announce(covered.announcement)
        }
    }

    // MARK: - Gestes

    /// L'eau ne bouge qu'à un ajout : un état reçu ou une annulation change le niveau d'un coup.
    private func add(_ key: SnapshotPreset) {
        // Le geste « toucher deux fois » et VoiceOver ne passent pas par le doigt.
        guard canAdd else { return }
        // Un verre de Boissons attend encore la fermeture de la feuille : il
        // passe d'abord, « Annuler » vise le dernier.
        uncover()
        withAnimation(reduceMotion ? nil : Brand.springy) {
            guard let added = note(key) else { return }
            offerUndo(added.drink)
            announce(added.announcement)
        }
    }

    /// Noté tout de suite, montré une fois la feuille refermée. Un second tap
    /// pendant qu'elle se referme ne note rien.
    private func add(fromDrinks key: SnapshotPreset) {
        guard sheet == .drinks else { return }
        covered = note(key)
        sheet = nil
    }

    private func note(_ key: SnapshotPreset) -> Covered? {
        let now = Date()
        let before = store.snapshot(at: now)
        guard let drink = store.add(ml: key.ml, drinkID: key.isWater ? nil : key.drinkID) else { return nil }
        let after = store.snapshot(at: now)
        var reachesGoal = false
        if let before, let after { reachesGoal = WatchAmounts.reachesGoal(from: before, to: after) }
        WKInterfaceDevice.current().play(reachesGoal ? .notification : .success)
        var announcement = String(format: String(localized: "Added: %@",
                                                 comment: "VoiceOver announcement after adding a drink; %@ is the amount and the drink"),
                                  WatchText.key(key, unit: before?.displayUnit ?? .cl))
        if reachesGoal {
            announcement += ". " + String(localized: "Goal reached!",
                                          comment: "Watch: VoiceOver announcement when the drink just added reaches the goal")
        }
        return Covered(before: before, drink: drink, announcement: announcement)
    }

    private func offerUndo(_ drink: UUID) {
        lastAdded = WatchUndo(drink: drink, now: .now, voiceOverRunning: isVoiceOverOn)
    }

    /// Un verre noté par Siri ou le bouton Action. Sous une feuille,
    /// « Annuler » ne se verrait pas : il attend qu'elle se referme.
    private func offerUndoLater() {
        guard sheet == nil, let later = store.takeUndoLater() else { return }
        // Un verre de Boissons attend encore la fermeture de la feuille : il est plus ancien.
        uncover()
        if let undo = later.undo(seenAt: .now, voiceOverRunning: isVoiceOverOn) { lastAdded = undo }
    }

    /// « Annuler », ou une prise balayée dans le journal.
    private func remove(_ drink: UUID) {
        // Déjà supprimée, ici ou sur l'iPhone : rien à dire ni à envoyer.
        guard store.ledger?.holds(drink) == true else { return }
        let now = Date()
        let removed = store.drinks(at: now).first { $0.id == drink }
        store.remove(drink)
        WKInterfaceDevice.current().play(.click)
        guard let snapshot = store.snapshot(at: now) else { return }
        let texts = [removed.map { drink in
            String(format: String(localized: "Drink removed: %@.", comment: "Watch: VoiceOver announcement; %@ is the amount and the drink"),
                   WatchText.drink(drink, unit: snapshot.displayUnit))
        }, WatchText.summary(snapshot)]
        announce(texts.compactMap { $0 }.joined(separator: " "))
    }

    /// Prioritaire : « Annuler » qui s'en va déplace VoiceOver, et la lecture du
    /// nouvel élément couperait la phrase.
    private func announce(_ text: String) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
