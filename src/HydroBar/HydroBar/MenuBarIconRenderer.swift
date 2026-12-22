//
//  MenuBarIconRenderer.swift
//  HydroBar
//
//  Icônes « template » de la barre de menu : monochromes, teintées par macOS
//  selon la barre (claire, sombre, Liquid Glass). L'icône était bleue ou verte,
//  ce qui détonne sur une barre teintée et se lit mal sur fond clair ; la
//  couleur reste disponible en option.
//
//  Une image template n'a qu'une couleur : seule l'opacité distingue la piste,
//  la progression et la pastille. La pastille est découpée dans l'anneau pour
//  rester lisible sans le rouge.
//

import AppKit

enum MenuBarIconRenderer {

    private static let size = NSSize(width: 18, height: 18)

    /// Anneau qui se remplit ; coche au centre une fois l'objectif atteint.
    static func ring(progress: Double, showBadge: Bool) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let radius: CGFloat = 6.6
            let lineWidth: CGFloat = 2.2

            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
            track.lineWidth = lineWidth
            NSColor.black.withAlphaComponent(0.3).setStroke()
            track.stroke()

            let fraction = min(max(progress, 0), 1)
            if fraction > 0 {
                // Sens horaire depuis midi, comme l'anneau du popover.
                let arc = NSBezierPath()
                arc.appendArc(withCenter: center, radius: radius,
                              startAngle: 90, endAngle: 90 - CGFloat(fraction) * 360, clockwise: true)
                arc.lineWidth = lineWidth
                arc.lineCapStyle = .round
                NSColor.black.setStroke()
                arc.stroke()
            }

            if GoalReach.isReached(ratio: progress) {
                let check = NSBezierPath()
                check.move(to: NSPoint(x: center.x - 2.8, y: center.y + 0.1))
                check.line(to: NSPoint(x: center.x - 0.8, y: center.y - 1.9))
                check.line(to: NSPoint(x: center.x + 3.0, y: center.y + 2.2))
                check.lineWidth = 1.6
                check.lineCapStyle = .round
                check.lineJoinStyle = .round
                NSColor.black.setStroke()
                check.stroke()
            }

            if showBadge { drawBadge(in: rect) }
            return true
        }
        image.isTemplate = true
        return image
    }

    /// Goutte qui se remplit par le bas. `tint` : couleur de l'option « icône
    /// colorée » ; sans elle, image template.
    static func drop(progress: Double, showBadge: Bool, tint: NSColor? = nil) -> NSImage {
        filledShape(progress: progress, showBadge: showBadge, tint: tint, path: dropPath)
    }

    /// Jauge verticale (capsule) qui se remplit par le bas.
    static func gauge(progress: Double, showBadge: Bool, tint: NSColor? = nil) -> NSImage {
        filledShape(progress: progress, showBadge: showBadge, tint: tint) { rect in
            NSBezierPath(roundedRect: rect.insetBy(dx: 5, dy: 1.5), xRadius: 3.5, yRadius: 3.5)
        }
    }

    /// Goutte : pointe en haut, fond circulaire, deux courbes de Bézier.
    private static func dropPath(in rect: NSRect) -> NSBezierPath {
        let midX = rect.midX
        let top = rect.maxY - 1.5
        let bottom = rect.minY + 1.5
        let radius: CGFloat = 5.6
        let centerY = bottom + radius
        let path = NSBezierPath()
        path.move(to: NSPoint(x: midX, y: top))
        path.curve(to: NSPoint(x: midX + radius, y: centerY),
                   controlPoint1: NSPoint(x: midX + 1.2, y: top - 3.5),
                   controlPoint2: NSPoint(x: midX + radius, y: centerY + 2.2))
        path.appendArc(withCenter: NSPoint(x: midX, y: centerY), radius: radius, startAngle: 0, endAngle: 180, clockwise: true)
        path.curve(to: NSPoint(x: midX, y: top),
                   controlPoint1: NSPoint(x: midX - radius, y: centerY + 2.2),
                   controlPoint2: NSPoint(x: midX - 1.2, y: top - 3.5))
        path.close()
        return path
    }

    /// Contour atténué, remplissage plein jusqu'à `progress` en découpant un
    /// rectangle dans la forme. Avec `tint`, l'image n'est plus un template.
    private static func filledShape(progress: Double, showBadge: Bool, tint: NSColor?,
                                    path makePath: @escaping (NSRect) -> NSBezierPath) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            let ink = tint ?? NSColor.black
            let shape = makePath(rect)
            shape.lineWidth = 1.5
            shape.lineJoinStyle = .round
            ink.withAlphaComponent(tint == nil ? 0.3 : 0.45).setStroke()
            shape.stroke()

            let fraction = CGFloat(min(max(progress, 0), 1))
            if fraction > 0 {
                NSGraphicsContext.saveGraphicsState()
                shape.addClip()
                let bounds = shape.bounds
                NSRect(x: rect.minX, y: bounds.minY, width: rect.width, height: bounds.height * fraction).clip()
                ink.setFill()
                shape.fill()
                NSGraphicsContext.restoreGraphicsState()
                // Le contour reste net une fois rempli.
                ink.setStroke()
                NSGraphicsContext.saveGraphicsState()
                NSRect(x: rect.minX, y: bounds.minY - 1, width: rect.width, height: bounds.height * fraction + (fraction >= 1 ? 3 : 1)).clip()
                shape.stroke()
                NSGraphicsContext.restoreGraphicsState()
            }

            if showBadge { drawBadge(in: rect, color: tint == nil ? .black : .systemRed) }
            return true
        }
        image.isTemplate = tint == nil
        return image
    }

    /// Pourcentage en texte.
    static func percentage(_ value: Int, showBadge: Bool) -> NSImage {
        let text = "\(value)%" as NSString
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
        let textSize = text.size(withAttributes: attributes)
        let imageSize = NSSize(width: ceil(textSize.width) + 8, height: 18)

        let image = NSImage(size: imageSize, flipped: false) { rect in
            text.draw(at: NSPoint(x: 4, y: (rect.height - textSize.height) / 2), withAttributes: attributes)
            if showBadge { drawBadge(in: rect) }
            return true
        }
        image.isTemplate = true
        return image
    }

    /// Pastille en haut à droite, détourée pour se détacher de ce qu'elle couvre.
    private static func drawBadge(in rect: NSRect, color: NSColor = .black) {
        let diameter: CGFloat = 6
        let badge = NSRect(x: rect.maxX - diameter, y: rect.maxY - diameter, width: diameter, height: diameter)
        guard let context = NSGraphicsContext.current else { return }

        context.compositingOperation = .clear
        NSBezierPath(ovalIn: badge.insetBy(dx: -1.2, dy: -1.2)).fill()
        context.compositingOperation = .sourceOver
        color.setFill()
        NSBezierPath(ovalIn: badge).fill()
    }
}
