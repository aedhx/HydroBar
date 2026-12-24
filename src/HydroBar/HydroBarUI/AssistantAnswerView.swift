//
//  AssistantAnswerView.swift
//  HydroBar
//
//  « Demander » sur l'iPhone : la réponse sous le champ, et la ligne
//  d'urgence. Une saisie comprise se vérifie dans le formulaire de la prise
//  oubliée ; les fiches sont celles de « Comprendre », texte et source tels
//  quels.
//

#if os(iOS)
import SwiftUI

struct AssistantAnswerView: View {
    @ObservedObject var manager: HydrationManager
    let answer: AssistantAnswer
    /// « Ajouter », et lui seul : la prise telle que corrigée.
    let onAdd: (_ ml: Double, _ drinkID: String, _ date: Date) -> Void

    var body: some View {
        switch answer {
        case .emergency(let kind, let number): emergency(kind, number: number)
        case .intake(let drinkID, let ml, let date, let isEstimated): intake(drinkID, ml: ml, date: date, isEstimated: isEstimated)
        // Journal revenu depuis : ni l'un ni l'autre des deux avis n'est vrai.
        case .readOnly: ReadOnlyNotice.current(manager)
        case .sentence(let text, let source): figure(text, source: source.flatMap(KnowledgeCard.card))
        case .cards(let ids): cards(KnowledgeCardRows(answer: ids))
        case .topics: topics
        }
    }

    /// Rien d'autre à côté : ni fiche, ni chiffre. Un malaise : le numéro
    /// d'abord. Des idées noires : les mots d'abord. Le grand bouton est en bas.
    private func emergency(_ kind: AssistantAnswer.Emergency, number: String?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if kind == .medical {
                EmergencyLink(number: number) {
                    sentence(AssistantAnswerText.emergencyCall(number: number))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: AssistantAnswerText.emergencyMessage(kind))
                .font(BrandFonts.text(kind == .medical ? 17 : 20, weight: .medium, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func intake(_ drinkID: String, ml: Double?, date: Date, isEstimated: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                sentence(ml == nil ? AssistantAnswerText.amountTitle : AssistantAnswerText.checkTitle)
                    .accessibilityAddTraits(.isHeader)
                note(AssistantAnswerText.intakeNote(isEstimated: isEstimated))
            }
            PastDrinkForm(manager: manager, check: IntakeCheck(drinkID: drinkID, ml: ml, date: date, onConfirm: onAdd))
                .tint(Brand.waterLight)
        }
    }

    private func figure(_ text: String, source: KnowledgeCard?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            sentence(text)
            if let source {
                KnowledgeSourceLinks(card: source)
                    .environment(\.knowledgeSourceFont, BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    .tint(Brand.waterLight)
            }
        }
    }

    private var topics: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                sentence(AssistantAnswerText.nothingFound)
                note(AssistantAnswerText.topicsTitle)
            }
            cards(KnowledgeCardRows(goalSuggestionsOff: manager.goalSuggestionsAreOff))
        }
    }

    private func cards(_ rows: KnowledgeCardRows) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 0) { rows.disclosureGroupStyle(CardDisclosureStyle()) }
            note(KnowledgeCardText.disclaimer)
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(verbatim: text)
            .font(BrandFonts.display(24, weight: .bold, relativeTo: .title2))
            .foregroundStyle(Brand.labelOnDark)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func note(_ text: String) -> some View {
        Text(verbatim: text)
            .font(BrandFonts.text(14, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Urgence

/// Ouvre le téléphone, qui demande confirmation : l'app n'appelle jamais
/// seule. Sans numéro connu, un simple texte.
struct EmergencyLink<Label: View>: View {
    let number: String?
    @ViewBuilder let label: Label

    var body: some View {
        if let url = AssistantAnswerText.phoneURL(number: number) {
            Link(destination: url) { label }
        } else {
            label
        }
    }
}

/// La ligne toujours visible, au-dessus du clavier. Discrète ; quand l'alerte
/// est donnée, elle devient le grand bouton d'appel, à portée du pouce.
struct EmergencyBar: View {
    let number: String?
    /// L'alerte donnée ; nil : la ligne discrète.
    let alert: AssistantAnswer.Emergency?

    /// Rouge sombre : le texte blanc y garde un contraste de 6 pour 1.
    private static let red = Color(red: 0.75, green: 0.09, blue: 0.14)

    var body: some View {
        EmergencyLink(number: number) {
            if let alert {
                label(AssistantAnswerText.emergencyCall(number: number), size: 20)
                    .foregroundStyle(number == nil ? Brand.labelOnDark : Brand.labelOnAction)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 60)
                    // Sans numéro, rien à toucher : pas l'air d'un bouton.
                    .background { background(isMedical: alert == .medical) }
                    .contentShape(shape)
            } else {
                label(AssistantAnswerText.emergencyLine(number: number), size: 14)
                    .foregroundStyle(Brand.labelOnDark2)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(PressableStyle())
        // Plafonnée : avec le clavier, elle prendrait la place de la réponse.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 14)
        .padding(.vertical, alert == nil ? 2 : 14)
        .overlay(alignment: .top) { Rectangle().fill(Brand.hairline).frame(height: 1) }
    }

    @ViewBuilder private func background(isMedical: Bool) -> some View {
        if number == nil {
            shape.fill(Brand.inset)
        } else if isMedical {
            PieceFill(shape, Self.red, felt: FeltFill(.rounded(20), tone: 0xBF1724, lift: .button))
        } else {
            PieceFill(shape, Brand.action, felt: FeltFill(.rounded(20), \.action, lift: .button))
        }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 20, style: .continuous) }

    private func label(_ text: String, size: CGFloat) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "phone.fill").accessibilityHidden(true)
            Text(verbatim: text)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(BrandFonts.text(size, weight: .semibold, relativeTo: size > 14 ? .title3 : .footnote))
    }
}

// MARK: - Habillage

/// Une fiche : la question sur toute la largeur, son chevron, la réponse
/// dessous. Un filet entre deux fiches.
private struct CardDisclosureStyle: DisclosureGroupStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : Brand.uiCurve(0.3)) { configuration.isExpanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    configuration.label
                        .font(BrandFonts.text(17, weight: .semibold, relativeTo: .body))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(.footnote, weight: .semibold))
                        .foregroundStyle(Brand.waterLight)
                        .rotationEffect(.degrees(configuration.isExpanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Brand.labelOnDark)
                .padding(.vertical, 12)
                .frame(minHeight: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityAddTraits(.isHeader)
            .accessibilityValue(configuration.isExpanded ? Text("Expanded", comment: "VoiceOver value of an open card")
                                : Text("Collapsed", comment: "VoiceOver value of a closed card"))
            if configuration.isExpanded {
                configuration.content
                    .font(BrandFonts.text(16, relativeTo: .body))
                    .environment(\.knowledgeSourceFont, BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
                    // Sans couleur imposée : les liens gardent la leur.
                    .tint(Brand.waterLight)
                    .padding(.bottom, 8)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Brand.hairline).frame(height: 1) }
        .clipped()
    }
}

#endif
