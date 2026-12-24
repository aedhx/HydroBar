//
//  Duo.swift
//  HydroBar
//
//  « À deux » (spec 2026-12-23-a-deux-design.md) : ce que deux personnes
//  partagent, et rien d'autre. Une bonne journée est une clé de jour ; jamais
//  une quantité, une boisson, un objectif ni une pause.
//
//  L'autre personne peut écrire ce qu'elle veut dans la zone, y compris dans
//  nos fiches : tout ce qui vient d'un `DuoSnapshot` se lit avec méfiance.
//  Pur : ni Date(), ni UserDefaults, ni réseau.
//

import Foundation

enum DuoRole: String, CaseIterable {
    /// La personne qui invite : la zone est chez elle.
    case owner
    case guest

    var other: DuoRole { self == .owner ? .guest : .owner }
}

/// Les fiches lues dans la zone, telles quelles.
struct DuoSnapshot: Equatable {
    struct Person: Equatable {
        /// Clés `DayKey`, chacune dans le fuseau de son auteur.
        var goodDays: Set<String> = []
        var name: String?
        var left = false
        /// Dernier « Santé ! » envoyé : une date du serveur, jamais celle
        /// d'un appareil, dont l'horloge peut être fausse.
        var cheersAt: Date?
    }

    /// Le rôle de l'utilisateur de cet appareil.
    var role: DuoRole
    var owner = Person()
    var guest = Person()
    /// Quelqu'un occupe la place, d'après le partage.
    var guestIn = false
    /// Entrée de l'invité, une date du serveur ; `nil` tant que personne
    /// n'est entré.
    var linkedAt: Date?

    var mine: Person { role == .owner ? owner : guest }
    var theirs: Person { role == .owner ? guest : owner }

    /// L'invité qui lit la zone y est forcément.
    var isGuestThere: Bool { guestIn || role == .guest }
    var isTogether: Bool { isGuestThere && !owner.left && !guest.left }
}

/// Ce que l'appareil retient d'une lecture à l'autre.
enum DuoLink: Equatable {
    /// Le début du lien. `dayKey` est figé dans le fuseau où l'appareil l'a
    /// appris : rien ne compte avant.
    struct Start: Equatable {
        let linkedAt: Date
        let dayKey: String
    }

    case none
    /// `since` : `nil` tant que le début n'est pas connu, rien ne compte.
    case live(DuoSnapshot, since: Start?)
    /// L'autre est parti, ou la zone n'existe plus.
    case ended
}

enum DuoState: Equatable {
    case none
    /// Invitation envoyée, place encore libre.
    case waiting
    case together(DuoTogether)
    case ended
}

struct DuoTogether: Equatable {
    struct Day: Equatable {
        let dayKey: String
        /// Bonne journée ; faux se montre par un vide, jamais « manqué ».
        let mine: Bool
        let theirs: Bool
    }

    let myName: String?
    let theirName: String?
    /// Jours du mois en cours où les deux ont eu une bonne journée.
    let goodDaysThisMonth: Int
    /// Les 7 derniers jours, du plus ancien à aujourd'hui.
    let recentDays: [Day]
    let cheersSentToday: Bool
    let cheersReceivedToday: Bool
}

enum DuoDays {
    /// Les clés des `count` derniers jours, du plus ancien à aujourd'hui.
    static func last(_ count: Int, now: Date, calendar: Calendar) -> [String] {
        (0..<count).reversed().compactMap { back in
            DayMath.day(-back, after: now, calendar: calendar).map { DayKey.string(for: $0, calendar: calendar) }
        }
    }
}

enum DuoName {
    static let maxLength = 30
    /// Le plus long émoji compte une dizaine d'éléments ; un caractère peut
    /// aussi porter des milliers d'accents.
    private static let maxScalars = 500

    /// Une ligne, sans espaces autour, 30 caractères affichés au plus ;
    /// `nil` s'il ne reste rien à voir. À passer à la saisie et à la lecture.
    static func cleaned(_ raw: String?) -> String? {
        let line = (raw ?? "").components(separatedBy: .newlines).joined(separator: " ")
        let shown = line.unicodeScalars.filter { !isStray($0) }.prefix(maxScalars)
        let name = String(String(String.UnicodeScalarView(shown)).trimmingCharacters(in: .whitespaces).prefix(maxLength))
            .trimmingCharacters(in: .whitespaces)
        return name.unicodeScalars.contains(where: isVisible) ? name : nil
    }

    /// Commandes et marques invisibles : certaines retournent le texte autour.
    /// Restent celles qui assemblent les émojis, les drapeaux et le persan.
    private static func isStray(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control: true
        case .format: !(scalar.properties.isJoinControl || (0xE0020...0xE007F).contains(scalar.value))
        default: false
        }
    }

    /// U+2800 est un braille sans aucun point : un signe pour Unicode, un
    /// vide à l'écran.
    private static func isVisible(_ scalar: Unicode.Scalar) -> Bool {
        guard !scalar.properties.isDefaultIgnorableCodePoint, scalar.value != 0x2800 else { return false }
        return switch scalar.properties.generalCategory {
        case .spaceSeparator, .nonspacingMark, .enclosingMark: false
        default: true
        }
    }
}
