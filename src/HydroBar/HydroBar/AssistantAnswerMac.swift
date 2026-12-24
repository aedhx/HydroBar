//
//  AssistantAnswerMac.swift
//  HydroBar
//
//  « Demander » sur le Mac : la réponse, avec les phrases et les fiches de
//  l'iPhone, et l'urgence. Un Mac ne sait pas toujours appeler : le numéro
//  s'affiche et se copie, rien ne s'ouvre.
//

import SwiftUI

/// Sous le champ. L'urgence a sa propre vue : `AssistantEmergencyMac`.
struct AssistantAnswerMac: View {
    @ObservedObject var manager: HydrationManager
    let answer: AssistantAnswer
    /// Le champ de la question a le focus : Entrée n'y ajoute rien.
    let isTypingQuestion: Bool
    /// « Ajouter », et lui seul : la prise telle que corrigée.
    let onAdd: (_ ml: Double, _ drinkID: String, _ date: Date) -> Void

    var body: some View {
        switch answer {
        case .emergency: EmptyView()
        case .intake(let drinkID, let ml, let date, let isEstimated): intake(drinkID, ml: ml, date: date, isEstimated: isEstimated)
        // Journal revenu depuis : l'avis serait faux.
        case .readOnly: if manager.isLogReadOnly { ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable) }
        case .sentence(let text, let source): figure(text, source: source.flatMap(KnowledgeCard.card))
        case .cards(let ids): cards(KnowledgeCardRows(answer: ids))
        case .topics: topics
        }
    }

    private func intake(_ drinkID: String, ml: Double?, date: Date, isEstimated: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                title(ml == nil ? AssistantAnswerText.amountTitle : AssistantAnswerText.checkTitle)
                    .accessibilityAddTraits(.isHeader)
                AssistantNoteMac(AssistantAnswerText.intakeNote(isEstimated: isEstimated))
            }
            PastDrinkForm(manager: manager, check: IntakeCheck(drinkID: drinkID, ml: ml, date: date, onConfirm: onAdd,
                                                               takesReturn: !isTypingQuestion))
        }
    }

    private func figure(_ text: String, source: KnowledgeCard?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            title(text)
            if let source { KnowledgeSourceLinks(card: source).environment(\.knowledgeSourceFont, Theme.Font.caption) }
        }
    }

    private var topics: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                title(AssistantAnswerText.nothingFound)
                AssistantNoteMac(AssistantAnswerText.topicsTitle)
            }
            cards(KnowledgeCardRows(goalSuggestionsOff: manager.goalSuggestionsAreOff))
        }
    }

    private func cards(_ rows: KnowledgeCardRows) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            rows
                .font(Theme.Font.callout)
                .environment(\.knowledgeSourceFont, Theme.Font.caption)
            AssistantNoteMac(KnowledgeCardText.disclaimer)
        }
    }

    private func title(_ text: String) -> some View {
        Text(verbatim: text)
            .font(Theme.Font.bodyEmphasis)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }
}

struct AssistantNoteMac: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(verbatim: text)
            .font(Theme.Font.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Urgence

/// Rien d'autre à côté : ni fiche, ni chiffre. Un malaise : le numéro
/// d'abord. Des idées noires : les mots d'abord.
struct AssistantEmergencyMac: View {
    let kind: AssistantAnswer.Emergency
    let number: String?

    /// Rouge sombre, comme sur l'iPhone : le texte blanc y garde un contraste de 6 pour 1.
    private static let red = Color(red: 0.75, green: 0.09, blue: 0.14)
    /// Le bleu de l'action, assez sombre pour du texte blanc.
    private static let blue = Color(red: 0.0, green: 0.36, blue: 0.75)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if kind == .medical {
                call
                message
            } else {
                message
                call
            }
        }
    }

    private var message: some View {
        Text(verbatim: AssistantAnswerText.emergencyMessage(kind))
            .font(.system(size: 14, weight: .medium))
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
    }

    /// Le numéro en grand. Sans numéro connu, une phrase, sans couleur ni bouton.
    @ViewBuilder private var call: some View {
        if let number {
            VStack(alignment: .leading, spacing: 8) {
                Label {
                    Text(verbatim: AssistantAnswerText.emergencyCall(number: number))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                } icon: {
                    Image(systemName: "phone.fill").accessibilityHidden(true)
                }
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .accessibilityAddTraits(.isHeader)
                CopyNumberButton(number: number)
                    .font(Theme.Font.calloutEmphasis)
                    .buttonStyle(.plain)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.18), in: Capsule())
            }
            .foregroundStyle(Color.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(kind == .medical ? Self.red : Self.blue, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
        } else {
            Text(verbatim: AssistantAnswerText.emergencyCall(number: nil))
                .font(.system(size: 16, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

/// La ligne toujours visible quand le champ est ouvert.
struct AssistantEmergencyLineMac: View {
    let number: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: "phone.fill").accessibilityHidden(true)
            Text(verbatim: AssistantAnswerText.emergencyLine(number: number))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Spacer(minLength: 4)
            if let number {
                CopyNumberButton(number: number)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
            }
        }
        .font(Theme.Font.captionMedium)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CopyNumberButton: View {
    let number: String
    @State private var isCopied = false

    private var title: String { isCopied ? AssistantAnswerText.numberCopied : AssistantAnswerText.copyNumber }

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(number, forType: .string)
            isCopied = true
            AccessibilityNotification.Announcement(AssistantAnswerText.numberCopied).post()
        } label: {
            Label(title, systemImage: isCopied ? "checkmark" : "doc.on.doc")
                .contentShape(Rectangle())
        }
        .help(title)
    }
}
