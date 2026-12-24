//
//  DuoTransport.swift
//  HydroBar
//
//  « À deux » : ce que l'app demande à iCloud, sans savoir comment. Les règles
//  (qui est à deux, quels jours partent) sont dans HydroBarCore.
//

import CloudKit

protocol DuoTransport: Sendable {
    /// Le lien à envoyer. Une invitation où personne n'est entré garde le sien.
    func createInvitation() async throws -> URL
    func accept(_ invitation: DuoInvitation) async throws
    /// `nil` : iCloud a répondu, et il n'y a pas de zone. Tout le reste est une
    /// erreur, dont on ne conclut rien.
    func snapshot() async throws -> DuoSnapshot?
    /// Écrit aussi mon profil. Celui de l'invité date le début du lien : à
    /// appeler juste après `accept`, même sans aucun jour.
    func publish(goodDays: Set<String>, removing: Set<String>, name: String) async throws
    func sendCheers() async throws
    /// Être prévenu du « Santé ! » de l'autre. À refaire si le texte change.
    func subscribeToCheers(title: String, body: String) async throws
    /// Qui a invité supprime toute la zone, qu'il parte ou qu'il retire
    /// l'autre ; l'invité retire ses jours, le dit, puis sort.
    func leave() async throws
}

/// Une invitation reçue.
enum DuoInvitation: @unchecked Sendable {
    /// Lien collé dans l'app.
    case link(URL)
    /// Lien touché : le système remet l'invitation déjà lue.
    case opened(CKShare.Metadata)
}

enum DuoTransportError: Error, Equatable {
    /// Aucune zone : ni invitation envoyée, ni lien.
    case notLinked
    case alreadyTogether
    case ownInvitation
    /// Un lien de partage iCloud, mais pas d'une invitation « À deux ».
    case notAnInvitation
    /// La zone existe, son partage manque ou ne se lit pas : on ne sait pas si
    /// quelqu'un est entré.
    case shareUnreadable
    /// L'invitation existe, mais iCloud ne rend pas son lien.
    case linkUnavailable
    /// Chacun a accepté l'invitation de l'autre en même temps, et supprimé la
    /// sienne : « Recommencez l'invitation ».
    case bothInvitationsGone
}
