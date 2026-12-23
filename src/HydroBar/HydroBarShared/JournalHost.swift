//
//  JournalHost.swift
//  HydroBar
//
//  Relire un journal indisponible, et noter une boisson sans passer par
//  l'écran (raccourci clavier, lien, intention, notification) : la note
//  « lecture seule » n'y est pas visible, un refus doit donc se dire ou
//  attendre. `HydrationManager` en est l'hôte ; les tests en ont un autre,
//  sur un fichier et un domaine jetables.
//

import Foundation

/// Ce que demande un bouton de notification.
enum NotificationDrink: Equatable {
    case amount(Double)
    /// Une touche, comptée en eau comme le bouton l'annonce.
    case preset(Int)
    /// Niveau atteint dans la gourde en cours, de 0 à 1.
    case bottleLevel(Double)
}

protocol JournalHost: AnyObject {
    var journal: HydrationStore { get }
    var settingsSync: SettingsSyncStore { get }
    var quickPresets: [QuickPreset] { get }
    var pendingDrinks: PendingDrinkQueue { get }
    var currentBottle: Int { get }
    var bottleCapacityMl: Double { get }
    func loadLog()
    /// Retire les totaux v1 comptés deux fois.
    func repairDoubledLegacyHistory()
    /// Le journal vient de redevenir lisible : synchro, prises en attente,
    /// rappels, widget.
    func journalDidReturn()
    /// Réglages modifiés avant que la synchro n'écoute : à envoyer quand elle
    /// démarrera, même si iCloud en connaît déjà une version.
    func resendSettings(_ keys: [String])
    /// Passe à la nouvelle journée si la date a changé.
    @discardableResult func rollOverIfNewDay() -> Bool
    /// Note les prises du widget qui attendent.
    @discardableResult func applyPendingWidgetDrinks() -> Bool
    @discardableResult func addDrink(amount: Double, drink: DrinkKind, bottle: Int?) -> IntakeEvent?
    func setBottleLevel(_ fraction: Double)
    /// Retire les rappels restés dans le Centre de notifications.
    func clearDeliveredReminders()
}

extension JournalHost {
    /// Minuteur, retour au premier plan, déverrouillage de l'iPhone, et avant
    /// toute boisson notée hors de l'écran.
    /// - Returns: `true` si le journal vient de redevenir lisible.
    @discardableResult
    func reloadJournalIfUnavailable() -> Bool {
        guard journal.isUnavailable else { return false }
        loadLog()
        guard !journal.isUnavailable else { return false }
        // Avant toute écriture d'un réglage, reçue ou locale.
        observeSettingsIfReadable()
        // Avant `journalDidReturn`, qui démarre la synchro.
        repairDoubledLegacyHistory()
        journalDidReturn()
        return true
    }

    /// Le journal et les réglages se débloquent ensemble : tant que l'un ne
    /// se lit pas, les autres peuvent se lire vides. Observés à ce moment-là,
    /// d'anciens réglages passeraient ensuite pour des changements récents.
    func observeSettingsIfReadable() {
        guard !journal.isUnavailable else { return }
        // D'abord : ce n'est pas un geste de la personne, et la synchro
        // n'écoute pas encore.
        let moved = HealthAnswers.moveOffSync(settingsSync)
        if !moved.isEmpty { resendSettings(moved) }
        settingsSync.startObserving()
    }

    /// Clés de jour écrites dans le calendrier de l'utilisateur par les
    /// premières versions. Dans `loadLog()`, avant de publier le journal :
    /// objectifs, série, jalons, réglages observés et synchro lisent ensuite
    /// des clés justes. Rien si le journal ne s'écrit pas.
    /// - Parameter sending: les fiches d'objectif à envoyer.
    func repairDayKeys(in defaults: UserDefaults, now: Date = Date(), sending: ([String]) -> Void) {
        guard !journal.isReadOnly else { return }
        DayKey.repairSettings(in: defaults, calendar: journal.calendar, now: now)
        journal.repairDayKeys(now: now, keepingCopy: journal.keepCopyBeforeDayKeys, beforeSaving: sending)
    }

    // MARK: - Raccourci, lien, intention

    /// Avant d'agir ou de répondre depuis Siri, Raccourcis ou une notification :
    /// l'app a pu dormir depuis hier, et des touches du widget attendre.
    func prepareForOutsideAction() {
        reloadJournalIfUnavailable()
        rollOverIfNewDay()
        applyPendingWidgetDrinks()
    }

    /// Rattrape le retard, et lève `JournalRefusal` si le journal refuse
    /// encore les écritures.
    func requireWritableJournal() throws {
        prepareForOutsideAction()
        if let refusal = journal.refusal { throw refusal }
    }

    /// Pour ce qui annonce le total du jour sans toucher au journal : illisible,
    /// il vaudrait 0.
    func requireReadableJournal() throws {
        prepareForOutsideAction()
        if journal.isUnavailable { throw JournalRefusal.unavailable }
    }

    func logWater(ml: Double) throws {
        try requireWritableJournal()
        guard addDrink(amount: ml, drink: DrinkCatalog.water, bottle: nil) != nil else { throw HydroBarIntentError.notLogged }
    }

    /// Les touches se lisent après le journal, qui porte les boissons perso.
    /// - Returns: la touche notée, `nil` si elle n'existe pas.
    @discardableResult
    func logPreset(at index: Int) throws -> QuickPreset? {
        try requireWritableJournal()
        let presets = quickPresets
        guard presets.indices.contains(index) else { return nil }
        let preset = presets[index]
        let drink = DrinkCatalog.resolve(preset.drinkID, custom: journal.log.customDrinks)
        guard addDrink(amount: preset.ml, drink: drink, bottle: nil) != nil else { throw HydroBarIntentError.notLogged }
        return preset
    }

    // MARK: - Notification

    /// Une notification ne peut pas répondre « refusé » : la prise attend dans
    /// la file du widget, appliquée une fois, à l'heure du toucher.
    func logFromNotification(_ drink: NotificationDrink, at date: Date = Date()) {
        prepareForOutsideAction()
        switch drink {
        case .amount(let ml):
            addOrQueue(ml, at: date)
        case .preset(let index):
            let presets = quickPresets
            guard presets.indices.contains(index) else { return }
            addOrQueue(presets[index].ml, at: date)
        case .bottleLevel(let fraction):
            if journal.isReadOnly {
                queue(PendingDrink(date: date, amountMl: fraction * bottleCapacityMl,
                                   bottle: currentBottle, bottleCapacityMl: bottleCapacityMl))
            } else {
                setBottleLevel(fraction)
            }
        }
    }

    private func addOrQueue(_ ml: Double, at date: Date) {
        if journal.isReadOnly {
            queue(PendingDrink(date: date, amountMl: ml))
        } else {
            addDrink(amount: ml, drink: DrinkCatalog.water, bottle: nil)
        }
    }

    /// Les rappels affichés partent, comme pour une prise notée : toucher un
    /// second « Gourde finie » compterait une gourde de plus.
    private func queue(_ drink: PendingDrink) {
        pendingDrinks.enqueue(drink)
        clearDeliveredReminders()
    }
}
