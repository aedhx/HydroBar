//
//  WatchIntents.swift
//  HydroBarWatch
//
//  Siri et le bouton Action (spec Apple Watch § 6). L'intention s'exécute dans
//  l'app, sans l'ouvrir : elle seule parle à l'iPhone. `WatchQuickAdd` décide.
//

import AppIntents
import Foundation

struct AddFirstKeyIntent: AppIntent {
    static let title: LocalizedStringResource = "Add a Drink"
    static let description = IntentDescription("Logs the first key of HydroBar: its amount and its drink.")
    static let openAppWhenRun = false

    /// Le système laisse une trentaine de secondes ; la personne, bien moins.
    private static let longestWait: Duration = .seconds(3)

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let now = Date()
        let store = WatchStore.shared, phone = PhoneLink.shared
        let drink = try await WatchQuickAdd.run {
            // La première touche a pu changer sur l'iPhone depuis le dernier état lu.
            phone.readLatestContext()
            return try store.addFirstKey(at: now)
        } connect: {
            await phone.connect(within: Self.longestWait)
        }
        guard let answer = store.answer(for: drink, at: now) else { throw WatchQuickAdd.Refusal.noState }
        return .result(dialog: "\(WatchText.answer(answer))")
    }
}

/// La phrase part traduite, comme la réponse : Raccourcis et Siri l'affichent
/// depuis leur propre processus et n'y trouvaient qu'une clé, en anglais.
extension WatchQuickAdd.Refusal: CustomLocalizedStringResourceConvertible {
    var localizedStringResource: LocalizedStringResource { "\(text)" }

    private var text: String {
        switch self {
        case .locked: String(localized: "Nothing was logged. Unlock your watch, then try again.")
        case .noState: String(localized: "Open HydroBar on your iPhone to begin.")
        case .notSaved: String(localized: "Nothing was logged: the watch couldn't save it. Try again.")
        }
    }
}

extension WatchText {
    /// « Ajouté : 25 cl, Eau. Aujourd'hui : 145 cl sur 200 cl (72 %). » Le total
    /// se dit comme sur l'iPhone.
    static func answer(_ answer: WatchQuickAdd.Answer) -> String {
        let snapshot = answer.snapshot
        let unit = snapshot.displayUnit
        var texts = [
            answer.outcome == .removed
                ? String(format: String(localized: "Drink removed: %@.", comment: "Watch: VoiceOver announcement; %@ is the amount and the drink"),
                         drink(answer.drink, unit: unit))
                : String(format: String(localized: "Added: %1$@, %2$@.",
                                        comment: "Watch: Siri's answer after logging a drink; the amount, then the drink. Followed by today's total"),
                         unit.format(ml: answer.drink.ml), drinkName(answer.drink.name)),
            String(format: String(localized: "Today: %@ of %@ (%lld%%).", comment: "Siri's answer; amounts and percentage of the daily goal"),
                   unit.format(ml: snapshot.currentMl), unit.format(ml: snapshot.targetMl), Int64(ProgressPercent.whole(snapshot.rawProgress))),
        ]
        if answer.outcome == .reachedGoal {
            texts.append(String(localized: "Goal reached!",
                                comment: "Watch: VoiceOver announcement when the drink just added reaches the goal"))
        }
        return texts.joined(separator: " ")
    }
}

/// Siri sur la montre ne prend que les raccourcis de l'app de la montre, et la
/// phrase exacte : les deux de l'iPhone, puis d'autres façons de les dire.
/// Chaque langue a les siennes, sans correspondance d'une langue à l'autre.
/// Le bouton Action propose aussi ce raccourci.
struct HydroBarWatchShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddFirstKeyIntent(),
            phrases: [
                "Add water in \(.applicationName)",
                "Log a drink in \(.applicationName)",
                "Log water in \(.applicationName)",
                "Log a glass in \(.applicationName)",
                "Add a glass in \(.applicationName)",
            ],
            shortTitle: "Add a Drink",
            systemImageName: "drop.fill"
        )
    }
}
