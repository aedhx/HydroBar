import Testing
@testable import HydroBar

/// Quand la note de sécurité se montre, fait remonter la vitre et se lit
/// (spec Cartes en feutrine § 2.5).
struct SafetyNoteDisplayTests {
    private typealias Scene = SafetyNoteDisplay.Scene
    private typealias Effects = SafetyNoteDisplay.Effects

    private static let nothing = Effects(scrollsToTop: false, announces: nil)

    /// L'écran ouvert sans note, premier calcul fait.
    private func opened(_ scene: Scene = Scene(note: nil)) -> SafetyNoteDisplay {
        var display = SafetyNoteDisplay(note: scene.note)
        #expect(display.update(scene) == Self.nothing)
        return display
    }

    @Test func aNoteAfterAnAddHereShowsScrollsAndSpeaksOnce() {
        var display = opened()
        let added = Scene(note: .fastIntake, isInScroll: true, addedHere: true)
        #expect(display.update(added) == Effects(scrollsToTop: true, announces: .fastIntake))
        #expect(display.shown == .fastIntake)
        // Même scène, puis « Annuler » s'en va : plus rien à faire.
        #expect(display.update(added) == Self.nothing)
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true)) == Self.nothing)
    }

    @Test func aNoteAboveTheKeysNeverScrolls() {
        var display = opened()
        #expect(display.update(Scene(note: .fastIntake, addedHere: true))
                == Effects(scrollsToTop: false, announces: .fastIntake))
    }

    @Test func aNewNoteWaitsForTheEndOfTheHold() {
        var display = opened()
        // L'appui dépasse l'objectif : rien ne bouge sous le doigt.
        #expect(display.update(Scene(note: .wellAboveGoal, isInScroll: true, isHolding: true)) == Self.nothing)
        #expect(display.shown == nil)
        // La prise est notée juste avant que l'écran sache l'appui fini.
        #expect(display.update(Scene(note: .wellAboveGoal, isInScroll: true, isHolding: true, addedHere: true))
                == Self.nothing)
        #expect(display.update(Scene(note: .wellAboveGoal, isInScroll: true, addedHere: true))
                == Effects(scrollsToTop: true, announces: .wellAboveGoal))
        #expect(display.shown == .wellAboveGoal)
    }

    @Test func aHoldThatAddsNothingShowsNothing() {
        var display = opened()
        _ = display.update(Scene(note: .wellAboveGoal, isHolding: true))
        #expect(display.update(Scene(note: nil)) == Self.nothing)
        #expect(display.shown == nil)
    }

    @Test func aNoteShownBeforeTheHoldStaysAndIsNotReadAgain() {
        var display = opened()
        _ = display.update(Scene(note: .fastIntake))
        #expect(display.update(Scene(note: .fastIntake, isHolding: true)) == Self.nothing)
        #expect(display.shown == .fastIntake)
        // Elle deviendrait une autre note pendant l'appui : l'ancienne reste.
        #expect(display.update(Scene(note: .wellAboveGoal, isHolding: true)) == Self.nothing)
        #expect(display.shown == .fastIntake)
        #expect(display.update(Scene(note: .fastIntake, isInScroll: false, addedHere: true)) == Self.nothing)
        #expect(display.shown == .fastIntake)
    }

    @Test func aNoteWithoutAnAddHereDoesNotScroll() {
        var display = opened()
        // Prise venue du Mac.
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true))
                == Effects(scrollsToTop: false, announces: .fastIntake))
        // L'heure passe : une note en remplace une autre, sans prise.
        #expect(display.update(Scene(note: .wellAboveGoal, isInScroll: true))
                == Effects(scrollsToTop: false, announces: .wellAboveGoal))
        #expect(display.shown == .wellAboveGoal)
    }

    @Test func aTextSizeThatMovesTheNoteScrollsToIt() {
        var display = opened()
        _ = display.update(Scene(note: .fastIntake))
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true))
                == Effects(scrollsToTop: true, announces: nil))
        #expect(display.update(Scene(note: .fastIntake)) == Self.nothing)
        // Pendant un appui, la remontée attend le relâchement.
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true, isHolding: true)) == Self.nothing)
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true))
                == Effects(scrollsToTop: true, announces: nil))
    }

    @Test func aNoteBornUnderASheetIsReadOnReturn() {
        var display = opened()
        #expect(display.update(Scene(note: .fastIntake, isHidden: true)) == Self.nothing)
        #expect(display.update(Scene(note: .fastIntake)) == Effects(scrollsToTop: false, announces: .fastIntake))
        // Une feuille ouverte puis refermée ensuite ne la relit pas.
        _ = display.update(Scene(note: .fastIntake, isHidden: true))
        #expect(display.update(Scene(note: .fastIntake)) == Self.nothing)
    }

    @Test func aNoteGoneBeforeTheReturnIsNotRead() {
        var display = opened()
        _ = display.update(Scene(note: .fastIntake, isHidden: true))
        _ = display.update(Scene(note: nil, isHidden: true))
        #expect(display.shown == nil)
        #expect(display.update(Scene(note: nil)) == Self.nothing)
    }

    @Test func theAnnouncementWaitsForTheSheetToLeave() {
        var display = opened()
        _ = display.update(Scene(note: .fastIntake, isHidden: true))
        // La feuille descend encore : la note a sa place, sans être lue.
        #expect(display.update(Scene(note: .fastIntake, isReturning: true)) == Self.nothing)
        #expect(display.shown == .fastIntake)
        #expect(display.update(Scene(note: .fastIntake)) == Effects(scrollsToTop: false, announces: .fastIntake))
        // Déjà lue : le retour suivant ne la relit pas.
        _ = display.update(Scene(note: .fastIntake, isHidden: true))
        _ = display.update(Scene(note: .fastIntake, isReturning: true))
        #expect(display.update(Scene(note: .fastIntake)) == Self.nothing)
    }

    @Test func aNoteGoneOrReplacedWhileTheSheetLeavesIsNotRead() {
        var closed = opened()
        _ = closed.update(Scene(note: .fastIntake, isHidden: true))
        _ = closed.update(Scene(note: .fastIntake, isReturning: true))
        _ = closed.update(Scene(note: nil, isReturning: true))
        #expect(closed.update(Scene(note: nil)) == Self.nothing)

        var replaced = opened()
        _ = replaced.update(Scene(note: .fastIntake, isHidden: true))
        #expect(replaced.update(Scene(note: .wellAboveGoal, isReturning: true)) == Self.nothing)
        #expect(replaced.update(Scene(note: .wellAboveGoal)) == Effects(scrollsToTop: false, announces: .wellAboveGoal))

        // Une autre feuille s'ouvre avant la fin : l'attente reprend.
        var covered = opened()
        _ = covered.update(Scene(note: .fastIntake, isHidden: true))
        _ = covered.update(Scene(note: .fastIntake, isReturning: true))
        #expect(covered.update(Scene(note: .fastIntake, isHidden: true)) == Self.nothing)
        #expect(covered.update(Scene(note: .fastIntake)) == Effects(scrollsToTop: false, announces: .fastIntake))
    }

    @Test func aNoteAlreadyThereAtLaunchStaysQuiet() {
        // Au lancement : à l'écran dès le premier rendu, sans remontée ni annonce,
        // ni alors ni au prochain changement.
        var display = opened(Scene(note: .fastIntake, isInScroll: true, isHidden: true))
        #expect(display.shown == .fastIntake)
        #expect(display.update(Scene(note: .fastIntake, isInScroll: true)) == Self.nothing)
    }

    @Test func aClosedNoteLeavesEvenDuringAHold() {
        var display = opened()
        _ = display.update(Scene(note: .fastIntake))
        #expect(display.update(Scene(note: nil, isHolding: true)) == Self.nothing)
        #expect(display.shown == nil)
    }
}
