//
//  HoldToAddButton.swift
//  HydroBariOS
//
//  Le pendant iPhone du HoldButton Mac : on maintient le doigt, le bouton se
//  remplit comme un verre, un retour haptique marque chaque palier. Une seule
//  prise, une seule entrée d'annulation à la fin (endHoldSession).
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
    @State private var isHolding = false
    @State private var timer: Timer?
    @State private var lastTotal: Double = 0
    @State private var steps = 0
    /// Numéro de la prise en cours : l'arrêt différé de VoiceOver ne coupe
    /// que la prise qui l'a lancé, jamais une prise plus récente.
    @State private var sessionID = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var label: String {
        isHolding
            ? "+" + manager.displayValue(for: manager.holdTotalMl)
            : String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
    }

    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        // Le libellé porte la taille : le bouton grandit avec Dynamic Type.
        Text(verbatim: label)
            .font(BrandFonts.text(18, weight: .bold, relativeTo: .headline))
            .foregroundStyle(.white)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                shape.fill(isHolding ? Brand.actionPressed : Brand.action)
                    .overlay(alignment: .bottom) {
                        GeometryReader { proxy in
                            // L'eau qui monte pendant l'appui : un voile, pas
                            // un liseré, d'où la valeur écrite en clair.
                            Rectangle()
                                .fill(Color.white.opacity(0.14))
                                .overlay(alignment: .top) {
                                    Rectangle().fill(Brand.waterLight.opacity(0.9)).frame(height: 2)
                                }
                                .frame(height: isHolding ? proxy.size.height * fill : 0)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
            }
            .overlay(shape.strokeBorder(Brand.keyRim, lineWidth: 1))
            .clipShape(shape)
            // L'appui enfonce la touche comme PressableStyle (0,97, courbe
            // du site en 0,2 s). L'animation ne porte que sur l'échelle : le
            // fond, le voile et le libellé changent comme avant, et le geste
            // ne change pas.
            .animation(reduceMotion ? nil : Brand.uiCurve(0.2)) {
                $0.scaleEffect(isHolding ? 0.97 : 1)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !isHolding { start() } }
                    .onEnded { _ in stop() }
            )
            .sensoryFeedback(.increase, trigger: steps)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: label))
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
            .onChange(of: isHolding) { onHoldChange(isHolding) }
            .onDisappear { stop() }
            // En arrière-plan, le geste peut ne jamais se terminer : on referme la prise.
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { stop() }
            }
    }

    private func start() {
        // Jamais deux prises ni deux minuteurs en même temps.
        guard !isHolding else { return }
        timer?.invalidate()
        sessionID += 1
        isHolding = true
        lastTotal = 0
        manager.beginHoldSession()
        timer = Timer.scheduledTimer(withTimeInterval: HoldToAdd.tickInterval, repeats: true) { _ in
            guard isHolding else { return }
            manager.addHeldWater(HoldToAdd.gulpMl)
            let total = manager.holdTotalMl
            steps += HoldToAdd.stepsCrossed(from: lastTotal, to: total)
            lastTotal = total
        }
    }

    private func stop() {
        guard isHolding else { return }
        isHolding = false
        timer?.invalidate()
        timer = nil
        manager.endHoldSession()
    }
}
