//
//  TodayTips.swift
//  HydroBariOS
//
//  Les trois astuces d'Aujourd'hui (spec 2026-12-21 § 3) : au plus une par
//  jour (`displayFrequency(.daily)`), une seule à la fois (`TipGroup`), sous
//  l'anneau, jamais en même temps qu'autre chose (`TipGate`). Les règles
//  vivent dans Core (`TipRules`) ; ici, TipKit les applique : chaque astuce
//  devient possible par son `@Parameter`, et s'invalide pour de bon quand sa
//  fonction est connue. × l'invalide aussi (TipKit, `.tipClosed`).
//
//  Debug : `-HBTips show` montre les trois ensemble, hors porte ;
//  `-HBTips reset` efface la mémoire de TipKit au lancement.
//

import SwiftUI
import TipKit

struct WidgetTip: Tip {
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.widgetTitle) }
    var message: Text? { Text(verbatim: TipText.widgetMessage) }
    var image: Image? { Image(systemName: "apps.iphone") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
}

struct ChallengesTip: Tip {
    static let openChallengesAction = "openChallenges"
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.challengesTitle) }
    var message: Text? { Text(verbatim: TipText.challengesMessage) }
    var image: Image? { Image(systemName: "flag.checkered") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
    var actions: [Action] { Action(id: Self.openChallengesAction, title: AlsoPageText.seeChallenges) }
}

struct QuickAddTip: Tip {
    @Parameter static var isEligible: Bool = false

    var title: Text { Text(verbatim: TipText.quickAddTitle) }
    var message: Text? { Text(verbatim: TipText.quickAddMessage) }
    var image: Image? { Image(systemName: "switch.2") }
    var rules: [Rule] { #Rule(Self.$isEligible) { $0 == true } }
}

enum TodayTips {
    /// Au lancement, avant tout rendu (`HydroBariOSApp.init`).
    static func configure() {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "HBTips") {
        case "show": Tips.showAllTipsForTesting()
        case "reset": try? Tips.resetDatastore()
        default: break
        }
        #endif
        try? Tips.configure([.displayFrequency(.daily)])
    }

    /// `-HBTips show` : les trois astuces ensemble, pour la recette.
    static var showsAllForTesting: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBTips") == "show"
        #else
        false
        #endif
    }

    /// Applique les règles de Core à TipKit.
    static func apply(_ facts: TipFacts) {
        WidgetTip.isEligible = TipRules.isEligible(.widget, facts: facts)
        ChallengesTip.isEligible = TipRules.isEligible(.challenges, facts: facts)
        QuickAddTip.isEligible = TipRules.isEligible(.quickAdd, facts: facts)
        if TipRules.isSpent(.widget, facts: facts) { WidgetTip().invalidate(reason: .actionPerformed) }
        if TipRules.isSpent(.challenges, facts: facts) { ChallengesTip().invalidate(reason: .actionPerformed) }
        if TipRules.isSpent(.quickAdd, facts: facts) { QuickAddTip().invalidate(reason: .actionPerformed) }
    }
}

/// Ce que l'emplacement et son hôte partagent : le groupe d'astuces et la
/// dernière fête.
@MainActor
final class TodayTipState: ObservableObject {
    let group = TipGroup(.firstAvailable) {
        WidgetTip()
        ChallengesTip()
        QuickAddTip()
    }
    /// La dernière fête de l'objectif, effacée une minute après.
    @Published var lastCelebration: Date?
}

/// L'hôte des astuces, posé sur tout l'écran Aujourd'hui : il vit même quand
/// aucune astuce n'est à l'écran. Un emplacement vide n'a ni `task` ni
/// `onChange` (SwiftUI ne les lance pas sur une vue sans contenu).
struct TodayTipsHost: ViewModifier {
    @ObservedObject var manager: HydrationManager
    /// `shownBurstID` d'Aujourd'hui : change à chaque fête de l'objectif.
    let celebration: Int

    @StateObject private var state = TodayTipState()

    func body(content: Content) -> some View {
        content
            .environmentObject(state)
            .onChange(of: celebration) { state.lastCelebration = .now }
            // La porte se rouvre seule une minute après la fête.
            .task(id: state.lastCelebration) {
                guard state.lastCelebration != nil else { return }
                try? await Task.sleep(for: .seconds(TipGate.quietAfterCelebration))
                if !Task.isCancelled { state.lastCelebration = nil }
            }
            // Après chaque prise et chaque défi commencé ou abandonné.
            .task(id: "\(manager.currentMl)/\(manager.activeChallenge?.id.rawValue ?? "-")") {
                TodayTips.apply(manager.tipFacts())
            }
    }
}

/// L'emplacement de l'astuce sous l'anneau : rien, ou une seule astuce.
struct TodayTipSlot: View {
    /// `TodayView.isCalm` : ni feuille, ni Modifier, ni ajout maintenu, ni « Annuler », ni médaillon.
    let isCalm: Bool
    /// Une plaque ponctuelle ou la note de sécurité est à l'écran.
    let plateShown: Bool
    let onShowChallenges: () -> Void

    @EnvironmentObject private var state: TodayTipState

    var body: some View {
        if TodayTips.showsAllForTesting {
            VStack(spacing: 10) {
                tipView(WidgetTip())
                tipView(ChallengesTip())
                tipView(QuickAddTip())
            }
        } else if mayShow, let tip = state.group.currentTip {
            tipView(tip)
        }
    }

    private var mayShow: Bool {
        let scene = TipScene(isCalm: isCalm, plateShown: plateShown, lastCelebration: state.lastCelebration,
                             reviewAskedOn: ReviewPrompt.lastRecord(in: .standard)?.date,
                             supportShownOn: SupportNudge.shownDay())
        return TipGate.mayShow(scene, now: .now, calendar: .current)
    }

    private func tipView(_ tip: any Tip) -> some View {
        TipView(tip) { action in
            guard action.id == ChallengesTip.openChallengesAction else { return }
            // La liste vue, l'astuce a fait son travail.
            ChallengesTip().invalidate(reason: .actionPerformed)
            onShowChallenges()
        }
        .modifier(TipLook())
    }
}

/// Sous le Verre, le style du système ; sous la Feutrine, une plaque découpée.
private struct TipLook: ViewModifier {
    @Environment(\.isFelt) private var isFelt

    func body(content: Content) -> some View {
        if isFelt {
            // La plaque est derrière `TipView`, qui couperait ses brins et son ombre.
            content.tipViewStyle(FeltTipStyle()).tipBackground(Color.clear).background { FeltFill(.plate, \.plate) }
        } else {
            content.tipBackground(Brand.inset)
        }
    }
}

private struct FeltTipStyle: TipViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 12) {
            configuration.image?
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(Brand.waterLight)
                .frame(width: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                configuration.title?
                    .font(BrandFonts.text(16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Brand.labelOnDark)
                configuration.message?
                    .font(BrandFonts.text(15, relativeTo: .subheadline))
                    .foregroundStyle(Brand.labelOnDark2)
                ForEach(configuration.actions) { action in
                    Button(action: action.handler) { action.label() }
                        .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Brand.waterLight)
                        .frame(minHeight: 44)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { configuration.tip.invalidate(reason: .tipClosed) } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Brand.labelOnDark2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .padding(.top, -12)
            .padding(.trailing, -12)
            .accessibilityLabel(Text("Close", comment: "Close button for a celebration or a note"))
        }
        .buttonStyle(PressableStyle())
        .multilineTextAlignment(.leading)
        .padding(14)
    }
}
