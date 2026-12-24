//
//  HoldToAddButton.swift
//  HydroBariOS
//
//  Le pendant iPhone du HoldButton Mac : on maintient le doigt, le bouton se
//  remplit comme un verre : un continu qui monte pendant l'appui, des tics à
//  chaque palier, le versement à la fin. Une seule prise, une seule entrée
//  d'annulation à la fin (endHoldSession).
//
//  La boisson du geste se règle dans le mode Modifier (spec Personnalisation
//  § 4.3, réglage local `holdDrinkID`) : « Maintenir pour ajouter · Café »
//  au repos, « +20 cl · Café » pendant l'appui. L'eau ne se nomme pas.
//
//  Un segment à droite (pastille de la boisson et chevron) ouvre le menu
//  « Choisir la boisson » (spec Correctifs perso § 6) : la même liste que
//  le mode Modifier, le même réglage local. Le geste de maintien ne couvre
//  que la zone du libellé : toucher le segment n'ajoute rien.
//
//  Habillage du site : bleu action (plus sombre pendant l'appui), coins de
//  14 pt, libellé blanc en Instrument Sans gras. Le remplissage est un voile
//  blanc qui monte, liseré d'eau claire : le libellé blanc reste lisible.
//

import SwiftUI

struct HoldToAddButton: View {
    @ObservedObject var manager: HydrationManager
    /// Prévient l'écran à chaque début et fin d'appui (il fait monter des
    /// bulles dans l'anneau). Un rappel plutôt qu'un Binding : l'état reste
    /// la propriété du bouton, l'écran ne fait que l'écouter.
    var onHoldChange: (Bool) -> Void = { _ in }
    /// La prise ajoutée à la fin de l'appui : l'écran propose « Annuler ».
    var onAdded: (IntakeEvent) -> Void = { _ in }
    @AppStorage(TodayLayout.holdDrinkKey) private var holdDrinkRaw = ""
    @State private var isHolding = false
    /// Remis à faux par le système quand le geste finit **ou est annulé** :
    /// `onEnded`, lui, n'est pas appelé dans le second cas.
    @GestureState private var isPressed = false
    @State private var timer: Timer?
    @State private var lastTotal: Double = 0
    @State private var steps = 0
    /// Compte les choix faits depuis le segment : seul ce menu déclenche le
    /// retour « sélection » (le mode Modifier change aussi `holdDrinkRaw`).
    @State private var drinkPicks = 0
    /// Numéro de la prise en cours : l'arrêt différé de VoiceOver ne coupe
    /// que la prise qui l'a lancé, jamais une prise plus récente.
    @State private var sessionID = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isFelt) private var isFelt
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Le segment « Choisir la boisson » et sa pastille suivent Dynamic Type.
    @ScaledMetric(relativeTo: .headline) private var segmentWidth: CGFloat = HoldLabelFit.segmentWidth
    @ScaledMetric(relativeTo: .headline) private var badgeSize: CGFloat = 22

    private var drink: DrinkKind { manager.holdDrink(raw: holdDrinkRaw) }

    // Au repos et pendant l'appui : le libellé, avec et sans le nom de la boisson.
    private var restShortLabel: String {
        String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
    }

    private var holdShortLabel: String { "+" + manager.displayValue(for: manager.holdTotalMl) }

    private var holdLabel: String {
        guard drink.id != DrinkCatalog.waterID else { return holdShortLabel }
        return String(format: String(localized: "%1$@ · %2$@", comment: "A key: the amount, then the drink name"),
                      holdShortLabel, manager.drinkName(drink))
    }

    private var restLabel: String {
        guard drink.id != DrinkCatalog.waterID else { return restShortLabel }
        return String(format: String(localized: "Hold to Add · %@",
                                     comment: "Hold to Add button when it logs another drink than water; %@ is the drink name"),
                      manager.drinkName(drink))
    }

    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        HStack(spacing: 0) {
            holdArea
            // Filet entre le maintien et le choix de la boisson.
            divider
                .frame(width: HoldLabelFit.dividerWidth)
                .padding(.vertical, 12)
                .accessibilityHidden(true)
            drinkMenu
        }
        // La rangée fait au moins 56 pt (toute la hauteur répond) et sa
        // hauteur suit le libellé : les zones en hauteur maximale
        // (maintien, segment) ne doivent pas gonfler le bouton.
        .frame(minHeight: 56)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .background {
            if isFelt {
                FeltFill(.key, \.action, lift: .button)
                    // Déjà prête sous le doigt : rien à dessiner au début de l'appui.
                    .overlay { FeltFill(.key, \.actionPressed, lift: .badge).opacity(isHolding ? 1 : 0) }
                    .overlay { water(fill).clipShape(shape) }
                    .overlay { FeltSeam(radius: 14, style: .button, \.actionStitch) }
            } else {
                shape.fill(isHolding ? Brand.actionPressed : Brand.action)
                    .overlay(alignment: .bottom) { water(fill) }
            }
        }
        .overlay { GlassRim(shape, Brand.keyRim) }
        .modifier(GlassClip(shape: shape))
        // L'appui enfonce la touche comme PressableStyle (0,97, courbe
        // du site en 0,2 s). L'animation ne porte que sur l'échelle.
        .animation(reduceMotion ? nil : Brand.uiCurve(0.2)) {
            $0.scaleEffect(isHolding ? 0.97 : 1)
        }
        .gatedSensoryFeedback(.increase, trigger: steps)
        .gatedSensoryFeedback(.selection, trigger: drinkPicks)
        .onChange(of: isHolding) { onHoldChange(isHolding) }
        // Retirée de l'écran, la touche ne verrait plus son propre changement :
        // l'appui fini est dit ici, sinon la note de sécurité attendrait toujours.
        .onDisappear { stop(); onHoldChange(false) }
        // En arrière-plan, le geste peut ne jamais se terminer : on referme la prise.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { stop() }
        }
        #if DEBUG
        .task { await debugHold() }
        #endif
    }

    #if DEBUG
    /// Debug `-HBHold <ml>` : l'appui part seul et s'arrête à cette quantité, sans se terminer (captures).
    private func debugHold() async {
        let target = UserDefaults.standard.double(forKey: "HBHold")
        guard target > 0 else { return }
        try? await Task.sleep(for: .seconds(1))
        start()
        while isHolding, manager.holdTotalMl < target { try? await Task.sleep(for: .milliseconds(10)) }
        timer?.invalidate()
    }
    #endif

    /// L'eau qui monte pendant l'appui : un voile, pas un liseré, d'où la valeur
    /// écrite en clair. Le bouton est bleu et son texte blanc dans les deux thèmes.
    private func water(_ fill: Double) -> some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(isFelt ? Color(FeltPalette.holdVeil) : Color.white.opacity(0.14))
                .overlay(alignment: .top) {
                    // Sous la Feutrine, une pièce posée sur l'autre : son ombre suffit, sans trait dans la valeur.
                    if isFelt {
                        LinearGradient(colors: [.clear, Color.black.opacity(0.3)], startPoint: .top, endPoint: .bottom)
                            .frame(height: 4).offset(y: -4)
                    } else {
                        Rectangle().fill(Brand.waterLine.opacity(0.9)).frame(height: 2)
                    }
                }
                .frame(height: isHolding ? proxy.size.height * fill : 0)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }

    /// Entre le maintien et le choix de la boisson : un filet, ou une couture.
    @ViewBuilder private var divider: some View {
        if isFelt { FeltSeam(style: .divider, \.actionStitch) } else { Rectangle().fill(Color.white.opacity(0.25)) }
    }

    /// La zone du maintien : le libellé, le geste et l'action VoiceOver.
    private var holdArea: some View {
        // Le libellé porte la taille : le bouton grandit avec Dynamic Type.
        // Pendant l'appui, le libellé du repos garde sa place, caché : la
        // hauteur de la touche ne change pas, l'écran ne bouge pas sous le doigt.
        fittedLabel(restLabel, short: restShortLabel, allowsTwoLines: dynamicTypeSize >= .xxLarge)
            .opacity(isHolding ? 0 : 1)
            .frame(maxWidth: .infinity)
            .overlay {
                if isHolding { fittedLabel(holdLabel, short: holdShortLabel, allowsTwoLines: false) }
            }
            .foregroundStyle(Brand.labelOnAction)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .padding(.vertical, 14)
            .padding(.horizontal, HoldLabelFit.labelPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isPressed) { _, state, _ in state = true }
            )
            .onChange(of: isPressed) { _, pressed in
                guard pressed else { return stop() }
                // Un appui VoiceOver coule encore : le doigt reprend la prise,
                // son arrêt différé ne la coupera plus.
                if isHolding { sessionID += 1 } else { start() }
            }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: isHolding ? holdLabel : restLabel))
            .accessibilityAddTraits(.isButton)
            // VoiceOver : un « appui » équivaut à maintenir une seconde, comme sur Mac.
            .accessibilityAction {
                guard !isHolding else { return }
                start()
                let session = sessionID
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    if session == sessionID { stop() }
                }
            }
    }

    /// Le libellé entier sur une ligne, un peu réduit s'il le faut. Sinon, aux
    /// tailles ordinaires, il perd le nom de la boisson plutôt que de prendre
    /// une seconde ligne à l'écran (la pastille la montre, VoiceOver la dit) ;
    /// à partir de xxLarge, deux lignes au plus, un mot n'est jamais coupé.
    /// Les essais sont écrits en dur : `ViewThatFits` plante sur un `ForEach`.
    private func fittedLabel(_ full: String, short: String, allowsTwoLines: Bool) -> some View {
        ViewThatFits(in: .horizontal) {
            labelText(full).lineLimit(1)
            labelText(full, scale: HoldLabelFit.middleFullLabelScale).lineLimit(1)
            labelText(full, scale: HoldLabelFit.minimumFullLabelScale).lineLimit(1)
            labelText(allowsTwoLines ? full : short)
                .lineLimit(allowsTwoLines ? 2 : 1)
                .minimumScaleFactor(allowsTwoLines ? HoldLabelFit.minimumTwoLineScale : HoldLabelFit.minimumScale)
        }
    }

    private func labelText(_ text: String, scale: CGFloat = 1) -> some View {
        Text(verbatim: text)
            .font(BrandFonts.text(HoldLabelFit.fontSize * scale, weight: .bold, relativeTo: .headline))
    }

    /// Le segment « Choisir la boisson » : pastille de la boisson du maintien
    /// et chevron ; le menu système coche la boisson actuelle.
    @ViewBuilder private var drinkMenu: some View {
        if isFelt {
            drinkMenu { FeltDrinkBadge(drink: drink, diameter: badgeSize) }
        } else {
            drinkMenu { GlassDrinkBadge(drink: drink, diameter: badgeSize) }
        }
    }

    private func drinkMenu(@ViewBuilder badge: () -> some View) -> some View {
        let current = drink
        let badge = badge()
        return Menu {
            Picker(selection: Binding(get: { current.id },
                                      set: { id in
                                          guard id != current.id else { return }
                                          holdDrinkRaw = TodayLayout.holdDrinkRaw(forChoice: id)
                                          drinkPicks += 1
                                      })) {
                ForEach(manager.holdDrinkChoices(raw: holdDrinkRaw)) { choice in
                    // DrinkBadge ne se dessine pas dans un menu système.
                    Label(manager.drinkName(choice), systemImage: choice.symbol).tag(choice.id)
                }
            } label: {
                Text("Choose the Drink", comment: "Hold to Add: the drink menu on the button (title and VoiceOver label)")
            }
        } label: {
            HStack(spacing: 3) {
                badge
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Brand.labelOnAction.opacity(0.85))
            }
            // Aux tailles d'accessibilité, la place va au libellé.
            .frame(width: dynamicTypeSize.isAccessibilitySize ? min(segmentWidth, HoldLabelFit.maximumSegmentWidth) : segmentWidth)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        // Pendant un maintien, la boisson ne change pas.
        .disabled(isHolding)
        .accessibilityLabel(Text("Choose the Drink", comment: "Hold to Add: the drink menu on the button (title and VoiceOver label)"))
        .accessibilityValue(Text(verbatim: manager.drinkName(current)))
    }

    private func start() {
        // Jamais deux prises ni deux minuteurs en même temps.
        // Journal en lecture seule : la prise ne commence pas.
        guard !isHolding, manager.beginHoldSession(drink: drink) else { return }
        timer?.invalidate()
        sessionID += 1
        isHolding = true
        lastTotal = 0
        HapticsService.shared.startHold(intensity: HapticPatterns.holdIntensity(holdTotalMl: 0))
        timer = Timer.scheduledTimer(withTimeInterval: HoldToAdd.tickInterval, repeats: true) { _ in
            guard isHolding else { return }
            manager.addHeldWater(HoldToAdd.gulpMl)
            let total = manager.holdTotalMl
            // Au plafond, le niveau s'arrête, l'haptique aussi.
            guard total > lastTotal else { return HapticsService.shared.stopHold() }
            steps += HoldToAdd.stepsCrossed(from: lastTotal, to: total)
            lastTotal = total
            HapticsService.shared.updateHold(intensity: HapticPatterns.holdIntensity(holdTotalMl: total))
        }
    }

    private func stop() {
        guard isHolding else { return }
        isHolding = false
        timer?.invalidate()
        timer = nil
        HapticsService.shared.stopHold()
        if let event = manager.endHoldSession() { onAdded(event) }
    }
}
