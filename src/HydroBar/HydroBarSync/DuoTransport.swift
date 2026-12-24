//
//  DuoTransport.swift
//  HydroBar
//
//  « À deux » : ce que l'app demande à iCloud, sans savoir comment. Les règles
//  (qui est à deux, quels jours partent) sont dans HydroBarCore.
//

import CloudKit

protocol DuoTransport: Sendable {
    /// Le lien à envoyer, mon profil écrit. Une invitation où personne n'est
    /// entré garde le sien.
    func createInvitation(name: String) async throws -> URL
    /// Écrit aussi mon profil : il date le début du lien. Refaite après une
    /// réponse perdue, l'acceptation réussit.
    func accept(_ invitation: DuoInvitation, name: String) async throws
    /// `nil` : iCloud a répondu, et il n'y a pas de zone. Tout le reste est une
    /// erreur, dont on ne conclut rien.
    func snapshot() async throws -> DuoSnapshot?
    /// Écrit aussi mon profil, s'il manque ou si le prénom change.
    /// - Parameter linkedAt: le début du lien pour lequel ces jours ont été
    ///   calculés. S'il n'est plus celui de la zone, rien ne part : une autre
    ///   personne a pu entrer. `nil`, début inconnu : seul le prénom part.
    func publish(goodDays: Set<String>, removing: Set<String>, name: String, linkedAt: Date?) async throws
    func sendCheers() async throws
    /// Être prévenu du « Santé ! » de l'autre. Le texte ne porte jamais de
    /// prénom : iCloud l'enregistre en clair.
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
    /// La place de cette invitation n'est plus à prendre.
    case invitationUsed
    /// Le lien touché ne peut pas être vérifié, et l'accepter supprimerait
    /// notre invitation : « Collez le lien ».
    case linkNeeded
    /// Le lien n'est plus celui pour lequel les jours ont été calculés.
    case linkChanged
    /// Deux zones à la fois, vues d'ici : on ne choisit pas. Seul `leave`
    /// passe, et il quitte tout.
    case severalLinks
    /// La zone existe, son partage manque ou ne se lit pas : on ne sait pas si
    /// quelqu'un est entré.
    case shareUnreadable
    /// Notre invitation est fermée, sa zone n'a pas pu être supprimée :
    /// personne ne peut plus y entrer. Inviter, accepter ou `leave` la
    /// suppriment.
    case invitationClosed
    /// L'invitation existe, mais iCloud ne rend pas son lien.
    case linkUnavailable
    /// Chacun a accepté l'invitation de l'autre en même temps, et supprimé la
    /// sienne : « Recommencez l'invitation ».
    case bothInvitationsGone
}
