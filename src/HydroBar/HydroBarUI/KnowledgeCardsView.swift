//
//  KnowledgeCardsView.swift
//  HydroBar
//
//  Les fiches « Comprendre » (spec Coach et assistant § A1), communes aux
//  réglages de l'iPhone et du Mac : une ligne par fiche, la réponse et sa
//  source dépliées au toucher. Et le lien « D'où vient ce chiffre ? », posé
//  là où l'objectif se choisit.
//

import SwiftUI

/// Les fiches, une ligne chacune, toutes repliées. À poser dans une
/// `Section` (iPhone) ou une colonne (Mac).
struct KnowledgeCardRows: View {
    let cards: [KnowledgeCard]
    @State private var expanded: Set<KnowledgeCard.ID> = KnowledgeDebug.expanded

    var body: some View {
        ForEach(cards) { card in
            KnowledgeCardRow(card: card, isExpanded: Binding(
                get: { expanded.contains(card.id) },
                set: { isOpen in
                    if isOpen { expanded.insert(card.id) } else { expanded.remove(card.id) }
                }))
        }
    }
}

private struct KnowledgeCardRow: View {
    let card: KnowledgeCard
    @Binding var isExpanded: Bool
    #if os(macOS)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #endif

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            KnowledgeCardAnswer(card: card)
                #if os(macOS)
                .padding(.top, 4)
                .padding(.bottom, 6)
                .padding(.leading, 12)
                #endif
        } label: {
            Text(verbatim: card.title)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                #if os(macOS)
                // Sur Mac, seul le chevron déplie : la question aussi, ici.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(Theme.motion(Theme.Motion.quick, reduceMotion: reduceMotion)) { isExpanded.toggle() }
                }
                #endif
        }
    }
}

/// La réponse, puis ses sources : un lien chacune.
struct KnowledgeCardAnswer: View {
    let card: KnowledgeCard
    @AppStorage("selectedUnit") private var unit = AppUnit.cl.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: card.answer)
                .foregroundStyle(Theme.label)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if card.id == .goalMethod, let units = KnowledgeCardText.goalUnits(unit: AppUnit(rawValue: unit) ?? .cl) {
                Text(verbatim: units)
                    .font(.footnote)
                    .foregroundStyle(Theme.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(card.sources, id: \.url) { source in
                Link(destination: source.url) {
                    Text(verbatim: KnowledgeCardText.source(source))
                        .font(.footnote)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        #if os(iOS)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                        #endif
                }
                // Dans une ligne de formulaire, chaque lien garde son propre toucher.
                #if os(iOS)
                .buttonStyle(.borderless)
                #else
                .buttonStyle(.link)
                .popoverFocusRing()
                #endif
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
    }
}

/// « D'où vient ce chiffre ? » : la fiche sur le calcul de l'objectif.
/// La police, la couleur et le style du bouton viennent de l'écran.
struct GoalOriginButton: View {
    /// Hauteur touchable hors d'une liste : 44 pt. Dans un formulaire, la
    /// ligne entière répond déjà et cette hauteur la ferait gonfler.
    var minHeight: CGFloat?

    var body: some View {
        KnowledgeCardButton(card: .goalMethod, opensAtLaunch: KnowledgeDebug.showsGoalOrigin) {
            Text(verbatim: KnowledgeCardText.goalOrigin)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                #if os(iOS)
                .frame(minHeight: minHeight)
                .contentShape(Rectangle())
                #endif
        }
    }
}

/// Un bouton qui ouvre une fiche, dans une feuille (iPhone) ou une bulle
/// (Mac, jamais une nouvelle fenêtre).
struct KnowledgeCardButton<Label: View>: View {
    private let card: KnowledgeCard?
    private let label: Label
    @State private var isShown: Bool
    #if os(iOS)
    /// Le thème de l'écran d'où l'on vient : la feuille, elle, relit celui de la scène.
    @Environment(\.isFelt) private var isFelt
    #endif

    init(card: KnowledgeCard.ID, opensAtLaunch: Bool = false, @ViewBuilder label: () -> Label) {
        self.card = KnowledgeCard.card(card)
        self.label = label()
        _isShown = State(initialValue: opensAtLaunch)
    }

    var body: some View {
        if let card {
            Button { isShown = true } label: { label }
                #if os(macOS)
                .popover(isPresented: $isShown, arrowEdge: .bottom) {
                    KnowledgeBubble(card: card)
                }
                #else
                .sheet(isPresented: $isShown) { KnowledgeCardSheet(card: card).sheetTheme(isFelt: isFelt) }
                #endif
        }
    }
}

#if os(macOS)
/// La bulle d'une fiche ouverte depuis le popover : un carré de la feutrine des cartes, flèche comprise.
struct KnowledgeBubble: View {
    let card: KnowledgeCard
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        KnowledgeCardPage(card: card)
            .padding(16)
            .frame(width: 320)
            .background { if isFelt { FeltCloth(\.card, grain: FeltFill.cardGrain).padding(-24) } }
    }
}
#endif

/// Une fiche seule : question, réponse, mention.
private struct KnowledgeCardPage: View {
    let card: KnowledgeCard

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: card.title)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            KnowledgeCardAnswer(card: card)
            Text(verbatim: KnowledgeCardText.disclaimer)
                .font(.footnote)
                .foregroundStyle(Theme.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        // La feuille et la bulle héritent du style donné au bouton : on repart
        // du texte ordinaire.
        .font(.body)
        .foregroundStyle(Theme.label)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if os(iOS)
private struct KnowledgeCardSheet: View {
    let card: KnowledgeCard
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        NavigationStack {
            ScrollView {
                if isFelt {
                    // Rien ne s'écrit à même le ciel, trop vif pour de petits textes.
                    KnowledgeCardPage(card: card)
                        .tint(Brand.waterLight)
                        .padding(18)
                        .cardSurface(.card)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                } else {
                    KnowledgeCardPage(card: card)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done", comment: "Onboarding navigation")) { dismiss() }
                        .feltText(\.ink)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
#endif

enum KnowledgeCardText {
    static var sectionTitle: String {
        String(localized: "Good to Know", comment: "Settings section: short sourced answers about hydration")
    }

    static var searchPrompt: String {
        String(localized: "Coffee, sleep, exercise…", comment: "Good to Know: placeholder of the search field, three example words")
    }

    static var nothingFound: String {
        String(localized: "No Matching Card", comment: "Good to Know: the search found nothing; every card is listed below")
    }

    static var goalOrigin: String {
        String(localized: "Where does this number come from?",
               comment: "Link under the daily goal: opens the card that explains it")
    }

    /// Ce que valent les fiches, puis à qui s'adresser.
    static var disclaimer: String {
        AlsoPageText.joined([
            String(localized: "These cards inform. They do not replace medical advice.",
                   comment: "Footer of the knowledge cards"),
            askYourDoctor,
        ])
    }

    /// La phrase déjà écrite sous l'objectif des réglages.
    static var askYourDoctor: String {
        String(localized: "If you're on treatment or a fluid restriction, ask your doctor.",
               comment: "Medical note under the daily goal setting")
    }

    /// Les chiffres de la fiche `goalMethod` en onces et en livres, pour qui
    /// compte ainsi ; `nil` sinon. Que des nombres et des unités : rien à traduire.
    static func goalUnits(unit: AppUnit, locale: Locale = .current) -> String? {
        guard unit == .oz || unit == .ozUK || GoalSuggestion.prefersPounds(locale: locale) else { return nil }
        let ounce = unit == .ozUK ? AppUnit.ozUK : .oz
        func ounces(_ ml: Double, digits: Int = 0) -> String {
            ounce.fromMl(ml).formatted(.number.precision(.fractionLength(digits)).locale(locale))
        }
        let rate = GoalSuggestion.millilitersPerKilogram, extra = UsageReason.active.goalSuggestionExtraMl
        let perPound = ounces(rate * GoalSuggestion.kilogramsPerPound, digits: 2)
        return "2 L ≈ \(ounces(2_000)) oz · \(Int(rate)) ml/kg ≈ \(perPound) oz/lb · \(Int(extra)) ml ≈ \(ounces(extra)) oz"
    }

    /// « Source : EFSA, 2017 ».
    static func source(_ source: KnowledgeCard.Source) -> String {
        let name = source.year.map { "\(source.organisation), \($0)" } ?? source.organisation
        return String(format: String(localized: "Source: %@",
                                     comment: "Under a knowledge card, link to its source; %@ is an organisation and a year"),
                      name)
    }
}

/// Debug `-HBKnowledge all|<fiches séparées par des virgules>` : fiches
/// dépliées ; `-HBKnowledge goal` : ouvre « D'où vient ce chiffre ? ».
/// Rien en Release.
private enum KnowledgeDebug {
    static var expanded: Set<KnowledgeCard.ID> {
        if value == "all" { return Set(KnowledgeCard.ID.allCases) }
        return Set((value ?? "").split(separator: ",").compactMap { KnowledgeCard.ID(rawValue: String($0)) })
    }

    static var showsGoalOrigin: Bool { value == "goal" }

    private static var value: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "HBKnowledge")
        #else
        nil
        #endif
    }
}
