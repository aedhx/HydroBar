//
//  HoldToAddButton.swift
//  HydroBariOS
//
//  Le pendant iPhone du HoldButton Mac : on maintient le doigt, le bouton se
//  remplit comme un verre, un retour haptique marque chaque palier. Une seule
//  prise, une seule entrée d'annulation à la fin (endHoldSession).
//

import SwiftUI

struct HoldToAddButton: View {
    @ObservedObject var manager: HydrationManager
    @State private var isHolding = false
    @State private var timer: Timer?
    @State private var lastTotal: Double = 0
    @State private var steps = 0

    private var label: String {
        isHolding
            ? "+" + manager.displayValue(for: manager.holdTotalMl)
            : String(localized: "Hold to Add", comment: "Button to add water continuously while pressed")
    }

    var body: some View {
        let fill = min(manager.holdTotalMl / HoldToAdd.fullFillMl, 1)
        RoundedRectangle(cornerRadius: Theme.Radius.control)
            .fill(Theme.water)
            .overlay(alignment: .bottom) {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(Color.cyan.opacity(0.85))
                        .frame(height: isHolding ? proxy.size.height * fill : 0)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
            .overlay {
                Text(verbatim: label)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control))
            .frame(height: 56)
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
                start()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { stop() }
            }
            .onDisappear { stop() }
    }

    private func start() {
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
