//
//  TodayView+Invitations.swift
//  HydroBariOS
//
//  Ce que la série calme, la raison d'usage et le pack Soutien ajoutent à
//  Aujourd'hui : la carte « Qu'est-ce qui vous amène ? » et la mention
//  Soutien, deux plaques ponctuelles parmi les autres (une seule à la fois,
//  spec Boissons sous l'anneau § 4), et le médaillon de jalon. À part pour
//  garder le corps de `TodayView` sous la limite de longueur du lint.
//

import SwiftUI

extension TodayView {
    /// La carte « Qu'est-ce qui vous amène ? » : une fois, pour qui a passé
    /// l'accueil (ou n'en a pas eu besoin) sans répondre. Jamais sous l'accueil.
    var showsReasonPrompt: Bool {
        !isCovered && UsageReasonCard.isNeeded(onboardingCompleted: manager.onboardingIsSettled,
                                               reason: manager.usageReason,
                                               asked: manager.usageReasonAsked)
    }

    /// La mention unique du pack Soutien, après 7 jours réguliers.
    var showsSupportNudge: Bool {
        guard !isCovered else { return false }
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "HBSupportNudge") && !supportNudgeShown && !showsReasonPrompt {
            return true
        }
        #endif
        // Pas encore su n'est pas verrouillé : pas de carte pour un acheteur au lancement.
        guard support.isResolved else { return false }
        return SupportNudge.isDue(flavour: support.flavour, onboardingSettled: manager.onboardingIsSettled,
                                  unlocked: support.isUnlocked, alreadyShown: supportNudgeShown,
                                  reasonPromptShowing: showsReasonPrompt, showStreak: manager.showStreak,
                                  totalRegularDays: manager.streakStatus.totalRegularDays,
                                  daysWithIntake: manager.daysWithIntake)
    }

    /// La carte de la raison et la mention Soutien, en fin de vitre, hors du
    /// mode Modifier, quand c'est leur tour (`shownPlate`).
    @ViewBuilder
    var invitationPlates: some View {
        if shownPlate == .usageReason, showsReasonPrompt {
            UsageReasonPrompt(manager: manager)
                .id(Self.reasonAnchor)
                .transition(.opacity)
                .simultaneousGesture(TapGesture().onEnded { closePlateWindow() })
        }
        if shownPlate == .supportNudge, showsSupportNudge {
            SupportNudgeCard(
                onDiscover: {
                    closePlateWindow()
                    supportNudgeShown = true
                    pendingSettingsDestination = .support
                    showsSettings = true
                },
                onDismiss: {
                    closePlateWindow()
                    supportNudgeShown = true
                })
                .id(Self.supportAnchor)
                // Pas d'astuce le jour de la mention (spec 2026-12-21 § 3.2).
                .onAppear { SupportNudge.noteShown() }
                .transition(.opacity)
        }
    }
}

extension TodayView {
    /// La puce de la série calme : bloc « Série » visible et série affichée.
    @ViewBuilder
    func streakChip(layout: TodayLayout) -> some View {
        if layout.isVisible(.streak), manager.showStreak {
            StreakChip(status: manager.streakStatus) { showsStreak = true }
        }
    }

    /// Note de sécurité (série calme) : au-dessus des touches. Elle fait
    /// attendre plaques ponctuelles et astuces ; la plaque « Annuler » garde
    /// sa place, au plus près du pouce. Aux tailles d'accessibilité, elle
    /// passe en haut de la partie qui défile (`showsNoteInScroll`).
    @ViewBuilder
    var safetyNotePlate: some View {
        if let note = manager.safetyNote {
            SafetyPlate(note: note) { manager.dismissSafetyNote() }
                .transition(.opacity)
        }
    }

    /// Aux tailles d'accessibilité, la note prendrait presque tout l'écran
    /// au-dessus des touches : elle défile avec le reste, avant l'anneau.
    var showsNoteInScroll: Bool {
        dynamicTypeSize.isAccessibilitySize && manager.safetyNote != nil
    }

    /// La note arrive, change ou s'en va : les plaques attendent ou reviennent.
    /// Une note nouvelle se montre (la vitre remonte si elle est dans le
    /// défilement) et VoiceOver la lit, après « Ajouté ».
    func safetyNoteChanged(from old: SafetyNote?, to new: SafetyNote?) {
        updateShownPlate()
        guard let new, new != old else { return }
        if showsNoteInScroll {
            withAnimation(reduceMotion ? nil : Self.plateCurve) { paneScroll.scrollTo(edge: .top) }
        }
        guard !isHidden else { return }
        var announcement = AttributedString("\(new.title). \(new.message)")
        announcement.accessibilitySpeechAnnouncementPriority = .low
        AccessibilityNotification.Announcement(announcement).post()
    }

    /// Identifiants de l'aperçu du journal et de la carte de la raison dans
    /// le défilement de la vitre.
    static let logAnchor = "todayLog"
    static let reasonAnchor = "reasonPrompt"
    static let supportAnchor = "supportNudge"
    /// Fin du défilement de la vitre (capture de recette `-HBTodayAnchor end`).
    static let endAnchor = "todayEnd"

    #if DEBUG
    /// Debug : `-HBTodayAnchor log|reason|support|end` fait défiler la vitre
    /// jusqu'à l'aperçu du journal, la carte de la raison, la mention Soutien
    /// ou la fin (captures de recette). La pastille du défi, sous l'anneau,
    /// n'a plus besoin de défilement.
    func debugScroll(_ reader: ScrollViewProxy) async {
        let anchors = ["log": Self.logAnchor, "reason": Self.reasonAnchor,
                       "support": Self.supportAnchor, "end": Self.endAnchor]
        guard let requested = UserDefaults.standard.string(forKey: "HBTodayAnchor"),
              let anchor = anchors[requested] else { return }
        try? await Task.sleep(for: .seconds(1.5))
        reader.scrollTo(anchor, anchor: .bottom)
    }
    #endif
}

/// Quand ouvrir la carte d'un jalon. La gerbe de l'anneau joue d'abord ; la
/// carte s'ouvre 1,2 s après. Pas de carte derrière une feuille, le verre,
/// l'accueil ou le tableau de bord (`covers`) : elle s'ouvre au retour. La
/// décision est dans Core (`MilestoneOpening`).
/// `RootView` la dessine, au-dessus du pager : posée ici, elle s'arrêterait
/// aux bords de la page.
struct MilestonePresenter: ViewModifier {
    @ObservedObject var manager: HydrationManager
    @ObservedObject var milestones: MilestoneTracker
    @Binding var presented: Milestone?
    let covers: Set<TodayCover>

    private var opening: MilestoneOpening {
        MilestoneOpening(pending: milestones.pending, presented: presented,
                         covers: covers, showStreak: manager.showStreak)
    }

    func body(content: Content) -> some View {
        content
            // La tâche repart à chaque changement de ce qui décide.
            .task(id: opening) {
                switch opening.step {
                case .wait: return
                case .clear: presented = nil
                case .open(let milestone):
                    do { try await Task.sleep(for: .seconds(1.2)) } catch { return }
                    if milestones.pending == milestone, presented == nil { presented = milestone }
                }
            }
    }
}
