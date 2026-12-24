//
//  HealthAlertText.swift
//  HydroBar
//
//  Les mots d'une urgence, d'une détresse et d'une question médicale, au-dessus
//  des fiches cherchées et dans le formulaire d'une boisson oubliée.
//

import Foundation

enum HealthAlertText {
    /// Celui de la région réglée sur l'appareil, sans localisation.
    static var number: String? { HealthAlert.emergencyNumber(region: Locale.current.region?.identifier) }

    /// La ligne visible sous toute recherche.
    static func line(number: String?) -> String {
        guard let number else {
            return String(localized: "Medical emergency? Call your country's emergency number.",
                          comment: "Good to Know: line under the search results, when the number of the country is unknown")
        }
        return format(String(localized: "Medical emergency? Call %@",
                             comment: "Good to Know: line under the search results, touch it to open the phone; %@ is the emergency number"), number)
    }

    static func call(number: String?) -> String {
        guard let number else {
            return String(localized: "Call your country's emergency number", comment: "Emergency message when the number is unknown")
        }
        return format(String(localized: "Call %@", comment: "Large emergency button; %@ is the emergency number"), number)
    }

    static func message(_ alert: HealthAlert) -> String {
        switch alert {
        case .emergency:
            String(localized: "This may be an emergency. HydroBar can't judge it: call, someone will tell you what to do.",
                   comment: "Emergency message, calm and short, under the number to call")
        case .distress:
            // swiftlint:disable:next line_length
            String(localized: "What you feel matters. You can talk about it now, to someone close or to a doctor. If you are in danger, call: someone answers day and night.",
                   comment: "Message shown for dark thoughts, gentle, above the emergency number")
        case .medical, .pregnancy:
            String(localized: "Your doctor is the right person for this question.",
                   comment: "Good to Know: above the cards, when the search is a medical question")
        }
    }

    /// Mac : le numéro se copie, rien ne s'ouvre.
    static var copyNumber: String {
        String(localized: "Copy the Number", comment: "Mac: button next to the emergency number")
    }

    static var numberCopied: String {
        String(localized: "Number Copied", comment: "Mac: the emergency number is now in the clipboard")
    }

    /// Ouvre le téléphone, qui demande confirmation : l'app n'appelle jamais seule.
    static func phoneURL(number: String?) -> URL? {
        number.flatMap { URL(string: "tel:\($0)") }
    }

    /// Un malaise : le numéro d'abord. Des idées noires : les mots d'abord.
    static func announcement(_ alert: HealthAlert, number: String?) -> String {
        guard alert.callsForHelp else { return message(alert) }
        let parts = [call(number: number) + ".", message(alert)]
        return AlsoPageText.joined(alert == .distress ? parts.reversed() : parts)
    }

    private static func format(_ format: String, _ number: String) -> String {
        String(format: format, number.replacingOccurrences(of: " ", with: "\u{00A0}"))
    }
}
