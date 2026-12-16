//
//  SupportStore.swift
//  HydroBarShared
//
//  Pack « Soutenir HydroBar » côté StoreKit 2 (spec § 3, § 4, § 7). Seul
//  fichier de l'app qui importe StoreKit : les règles vivent dans
//  SupportPack (Core), le manager ne reçoit qu'un booléen.
//

import Combine
import Foundation
import StoreKit

@MainActor
final class SupportStore: ObservableObject {
    enum State: Equatable {
        case idle, purchasing, pending, failed(String)
    }

    /// Debug : `-HBSupport locked|unlocked|legacy` force l'état, pour les captures.
    enum DebugOverride: String {
        case locked, unlocked, legacy
    }

    let flavour: SupportFlavour

    /// Les trois paliers, du moins cher au plus cher.
    @Published private(set) var products: [Product] = []
    /// Le chargement des produits est terminé, réussi ou non : distingue « en cours » de « indisponible ».
    @Published private(set) var productsLoaded = false
    /// Un des trois produits figure dans les droits actuels, vérifié et non remboursé.
    @Published private(set) var hasPurchase = false
    /// Copie achetée du temps où l'app était payante (spec § 4).
    @Published private(set) var isLegacyBuyer: Bool
    @Published private(set) var state: State = .idle
    /// L'état de déblocage est établi : DMG, forçage de debug, ancien acheteur
    /// en cache, ou premier passage sur les droits StoreKit terminé. Avant,
    /// `isUnlocked == false` veut dire « pas encore su », pas « verrouillé ».
    @Published private(set) var isResolved: Bool

    private let legacyCache: UserDefaults
    private let forced: DebugOverride?
    private var updatesTask: Task<Void, Never>?
    private var started = false

    init(flavour: SupportFlavour, legacyCache: UserDefaults = .standard) {
        self.flavour = flavour
        self.legacyCache = legacyCache
        let override = Self.activeDebugOverride
        self.forced = override
        let cachedLegacy = legacyCache.bool(forKey: SupportPack.legacyCacheKey)
        self.isLegacyBuyer = Self.applying(override, toLegacy: cachedLegacy)
        self.isResolved = flavour == .direct || override != nil || cachedLegacy
    }

    deinit {
        updatesTask?.cancel()
    }

    var isUnlocked: Bool {
        Self.resolveUnlocked(flavour: flavour, hasPurchase: hasPurchase,
                             isLegacy: isLegacyBuyer, override: forced)
    }

    /// `isUnlocked` à chaque changement, calculé sur les nouvelles valeurs,
    /// et seulement une fois l'état établi (`isResolved`) : rien n'est émis
    /// tant qu'on ne sait pas. `@Published` émet avant l'affectation : relire
    /// `isUnlocked` dans un `onReceive` donnerait encore l'ancienne valeur.
    var isUnlockedPublisher: AnyPublisher<Bool, Never> {
        let flavour = flavour
        let override = forced
        return Publishers.CombineLatest3($hasPurchase, $isLegacyBuyer, $isResolved)
            .filter { _, _, isResolved in isResolved }
            .map { hasPurchase, isLegacy, _ in
                Self.resolveUnlocked(flavour: flavour, hasPurchase: hasPurchase,
                                     isLegacy: isLegacy, override: override)
            }
            .removeDuplicates()
            .eraseToAnyPublisher()
    }

    // MARK: - Démarrage

    /// À appeler au lancement. Sans effet pour la version DMG, et au second appel.
    func start() {
        guard flavour == .appStore, !started else { return }
        started = true

        // Achats en attente (« Demander à acheter »), remboursements, achats
        // faits sur un autre appareil : ils arrivent ici, app ouverte.
        updatesTask = Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.refreshEntitlements()
            }
        }

        Task {
            await loadProducts()
            await refreshEntitlements()
            await refreshLegacy()
        }
    }

    // MARK: - Achat

    func purchase(_ product: Product) async {
        state = .purchasing
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                await refreshEntitlements()
                state = .idle
            case .success(.unverified):
                state = .failed(String(localized: "The purchase could not be verified.",
                                       comment: "Support pack: purchase verification failed"))
            case .pending:
                state = .pending
            case .userCancelled:
                state = .idle
            @unknown default:
                state = .idle
            }
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// « Restaurer mes achats » (exigé par Apple).
    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
        await refreshLegacy()
    }

    // MARK: - StoreKit

    private func loadProducts() async {
        products = (try? await Product.products(for: SupportPack.productIDs))?
            .sorted { $0.price < $1.price } ?? []
        productsLoaded = true
    }

    private func refreshEntitlements() async {
        var found = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               SupportPack.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                found = true
            }
        }
        hasPurchase = Self.applying(forced, toPurchase: found)
        // Après hasPurchase : l'émission d'isResolved porte déjà le bon achat.
        if !isResolved { isResolved = true }
    }

    /// Hors ligne ou copie non vérifiée : on ne conclut rien, la valeur en
    /// cache reste (spec § 4). Le cache garde la vraie valeur, jamais le forçage.
    private func refreshLegacy() async {
        guard case .verified(let app)? = try? await AppTransaction.shared else { return }
        let legacy = SupportPack.isLegacyBuyer(originalPurchaseDate: app.originalPurchaseDate,
                                               paidEraEnd: SupportPack.paidEraEnd)
        legacyCache.set(legacy, forKey: SupportPack.legacyCacheKey)
        isLegacyBuyer = Self.applying(forced, toLegacy: legacy)
    }

    // MARK: - Règles pures

    nonisolated static func debugOverride(_ raw: String?) -> DebugOverride? {
        raw.flatMap(DebugOverride.init(rawValue:))
    }

    nonisolated static func resolveUnlocked(flavour: SupportFlavour, hasPurchase: Bool,
                                            isLegacy: Bool, override: DebugOverride?) -> Bool {
        switch override {
        case .locked: return false
        case .unlocked: return true
        case .legacy, nil:
            return SupportPack.isUnlocked(flavour: flavour, hasPurchase: hasPurchase, isLegacy: isLegacy)
        }
    }

    private nonisolated static func applying(_ override: DebugOverride?, toLegacy value: Bool) -> Bool {
        switch override {
        case .locked: return false
        case .legacy: return true
        case .unlocked, nil: return value
        }
    }

    private nonisolated static func applying(_ override: DebugOverride?, toPurchase value: Bool) -> Bool {
        override == .locked ? false : value
    }

    /// Toujours nil en Release.
    private nonisolated static var activeDebugOverride: DebugOverride? {
        #if DEBUG
        debugOverride(UserDefaults.standard.string(forKey: "HBSupport"))
        #else
        nil
        #endif
    }
}
