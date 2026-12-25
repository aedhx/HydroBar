//
//  HoldButton.swift
//  HydroBar
//
//  « Maintenir pour ajouter » dans le popover. Une NSView, qui reçoit
//  mouseDown et mouseUp elle-même : fiable dans un popover de barre des menus,
//  où la chaîne d'événements avale parfois les gestes de SwiftUI.
//

import AppKit
import SwiftUI

/// Le bouton selon le thème. Sous la Feutrine, la matière est derrière, en SwiftUI, et la vue
/// AppKit n'écrit que le libellé : c'est toujours elle qui reçoit l'appui.
struct ThemedHoldButton: View {
    let label: String
    let isHolding: Bool
    /// Niveau d'eau dans le bouton pendant l'appui, de 0 à 1.
    let fillFraction: CGFloat
    let onPress: () -> Void
    let onRelease: () -> Void
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        HoldButton(label: label, isHolding: isHolding, isFelt: isFelt, fillFraction: fillFraction, onPress: onPress, onRelease: onRelease)
            .background { if isFelt { cloth } }
    }

    private var cloth: some View {
        let shape = RoundedRectangle(cornerRadius: FeltPopover.key)
        return FeltFill(.rounded(FeltPopover.key), \.action, lift: .piece)
            // Déjà prête sous le doigt : rien à dessiner au début de l'appui.
            .overlay { FeltFill(.rounded(FeltPopover.key), \.actionPressed, lift: .badge).opacity(isHolding ? 1 : 0) }
            .overlay { water.clipShape(shape) }
            .overlay { FeltSeam(radius: FeltPopover.key, style: .popoverButton, \.actionStitch) }
    }

    /// L'eau qui monte : un voile clair, posé sur l'autre pièce par son ombre.
    private var water: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(Color(FeltPalette.holdVeil))
                .overlay(alignment: .top) {
                    LinearGradient(colors: [.clear, .black.opacity(0.3)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 3)
                        .offset(y: -3)
                }
                .frame(height: isHolding ? proxy.size.height * min(fillFraction, 1) : 0)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}

struct HoldButton: NSViewRepresentable {
    var label: String
    var isHolding: Bool
    /// Sous la Feutrine, ni aplat ni eau : la matière est derrière.
    var isFelt = false
    /// Niveau d'eau dans le bouton pendant l'appui, de 0 à 1.
    var fillFraction: CGFloat = 0
    var onPress: () -> Void
    var onRelease: () -> Void

    func makeNSView(context: Context) -> HoldButtonNSView {
        let view = HoldButtonNSView()
        view.label = label
        view.onPress = onPress
        view.onRelease = onRelease
        return view
    }

    func updateNSView(_ nsView: HoldButtonNSView, context: Context) {
        nsView.label = label
        nsView.onPress = onPress
        nsView.onRelease = onRelease
        nsView.isHolding = isHolding
        nsView.isFelt = isFelt
        nsView.fillFraction = fillFraction
        nsView.needsDisplay = true
    }
}

class HoldButtonNSView: NSView {
    var label: String = ""
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?
    var isHolding: Bool = false
    var isFelt = false
    var fillFraction: CGFloat = 0
    /// Numéro de l'appui en cours : l'arrêt différé de VoiceOver ne coupe que
    /// celui qui l'a lancé.
    private var session = 0

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        session += 1
        onPress?()
    }

    override func mouseUp(with event: NSEvent) {
        onRelease?()
    }

    // MARK: Accessibilité (F7)
    // Une NSView dessinée à la main est invisible pour VoiceOver. Elle se
    // présente comme un bouton ; un « appui » VoiceOver équivaut à maintenir
    // une seconde, un appui long n'ayant pas d'équivalent au clavier.

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { label }

    override func accessibilityPerformPress() -> Bool {
        session += 1
        let current = session
        onPress?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self, self.session == current else { return }
            self.onRelease?()
        }
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        if !isFelt { drawGlass() }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: isFelt ? .semibold : .medium),
            .foregroundColor: NSColor.white
        ]
        let size = (label as NSString).size(withAttributes: attrs)
        let rect = NSRect(
            x: (bounds.width - size.width) / 2,
            y: (bounds.height - size.height) / 2,
            width: size.width,
            height: size.height
        )
        (label as NSString).draw(in: rect, withAttributes: attrs)
    }

    /// L'aplat, et l'eau qui monte pendant l'appui.
    private func drawGlass() {
        let path = NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.control, yRadius: Theme.Radius.control)
        Theme.NS.water.setFill()
        path.fill()

        // Pendant l'appui, le bouton se remplit comme un verre (v2) : on voit
        // combien on a versé, et quand relâcher.
        if isHolding, fillFraction > 0 {
            NSGraphicsContext.saveGraphicsState()
            path.addClip()
            let level = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height * min(fillFraction, 1))
            NSColor.systemCyan.withAlphaComponent(0.85).setFill()
            NSBezierPath(rect: level).fill()
            NSGraphicsContext.restoreGraphicsState()
        }
    }
}
