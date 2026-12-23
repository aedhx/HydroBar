//
//  HabitCueEditing.swift
//  HydroBar
//
//  L'éditeur du déclic ouvert dans le popover Mac, depuis Aujourd'hui ou les
//  statistiques : une seule saisie, une seule règle. Fermer le popover la
//  garde une demi-heure. Seuls « Annuler », Échap et « Enregistrer » (ou
//  « Retirer ce moment ») l'effacent avant. Pur.
//

import Foundation

struct HabitCueEditing: Equatable {
    /// Là où l'éditeur prend la place du contenu.
    enum Place { case today, statistics }

    /// Popover fermé, la saisie se garde ce temps-là, le même jour.
    static let heldFor: TimeInterval = 30 * 60

    private(set) var draft: HabitCueDraft?
    private(set) var place = Place.today
    /// Ouvert depuis « En faire une habitude ? » : fermer l'éditeur y répond.
    private(set) var isFromOffer = false
    private var closedAt: Date?

    init() {}

    func isOpen(in place: Place) -> Bool { draft != nil && self.place == place }

    /// Une saisie en cours continue, même rouverte d'un autre endroit : rien
    /// de tapé ne se perd.
    mutating func open(_ draft: HabitCueDraft, in place: Place, fromOffer: Bool = false) {
        if self.draft == nil { self.draft = draft }
        self.place = place
        isFromOffer = isFromOffer || fromOffer
    }

    /// Ce que la personne tape. Un champ qui se vide en disparaissant ne rouvre rien.
    mutating func update(_ draft: HabitCueDraft) {
        if self.draft?.id == draft.id { self.draft = draft }
    }

    mutating func popoverClosed(at now: Date) {
        if draft != nil { closedAt = now }
    }

    /// - Parameter isAllowed: faux si un suivi médical choisi entre-temps retire « Vos habitudes ».
    /// - Returns: vrai si la saisie vient d'être effacée : le popover s'ouvre alors sur Aujourd'hui.
    mutating func popoverOpened(at now: Date, isAllowed: Bool, calendar: Calendar) -> Bool {
        guard draft != nil, let closedAt else { return false }
        self.closedAt = nil
        let isHeld = (0...Self.heldFor).contains(now.timeIntervalSince(closedAt)) && calendar.isDate(now, inSameDayAs: closedAt)
        guard !isHeld || !isAllowed else { return false }
        finish()
        return true
    }

    /// Annulé, enregistré ou retiré.
    mutating func finish() { self = Self() }
}
