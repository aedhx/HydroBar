//
//  MilestoneCard.swift
//  HydroBar
//
//  La carte d'un jalon (spec Cartes en feutrine § 1.2 et 1.3) : le ciel, un
//  astre, le chiffre, sept vagues tirées des sept derniers jours, la goutte et
//  la phrase. Aucune quantité, et jamais la raison d'usage. Rendue en image
//  par `FeltCardRenderer`, et montrée telle quelle par `MilestoneOverlay`.
//

import SwiftUI

struct MilestoneCard: View {
    let milestone: Milestone
    /// Les parts des 7 derniers jours (`FeltWaves.shares`).
    let shares: [Double]

    private var scene: MilestoneScene { milestone.scene }

    var body: some View {
        let waves = FeltWaves.waves(shares: shares)
        ZStack {
            FeltPiece(path: Path(CGRect(origin: .zero, size: FeltCard.size)), color: palette.sky, shadowRadius: 0)
            if scene.isNight { stars }
            if let star = scene.star { sun(star) }
            FeltCutout(asset: milestone.numeralAsset, color: FeltColor.cream)
                .frame(width: scene.numeral.width, height: scene.numeral.height)
                .position(x: scene.numeral.midX, y: scene.numeral.midY)
            if milestone == .firstRing {
                // L'anneau est cousu sur sa ligne médiane.
                FeltStitch(path: Path(ellipseIn: scene.numeral.cgRect.insetBy(dx: 55, dy: 55)), color: FeltColor.water)
            }
            ForEach(Array(waves.enumerated()), id: \.offset) { index, wave in
                if index == FeltWaves.firstInFront {
                    // Le sourire frôle cette vague : son ombre tombe derrière la
                    // goutte. Devant, elle ne garde qu'un trait de contact.
                    FeltPiece(path: wave.body, color: FeltColor.waves[index])
                    FeltMascot(frame: scene.mascot)
                    FeltWaveView(wave: wave, color: FeltColor.waves[index], stitch: FeltColor.blueStitch,
                                 shadowRadius: 2, shadowOffset: -1)
                } else {
                    FeltWaveView(wave: wave, color: FeltColor.waves[index],
                                 stitch: index < FeltWaves.firstInFront ? FeltColor.paleStitch : FeltColor.blueStitch)
                }
            }
            words
        }
    }

    // MARK: - Ciel

    private var palette: (sky: Color, sun: Color, stitch: Color) {
        switch milestone {
        case .firstRing: (FeltColor.hex(0xF9B9A6), FeltColor.cream, FeltColor.orange)
        case .days7: (FeltColor.hex(0xF79A63), FeltColor.hex(0xFFD667), FeltColor.hex(0xFFF1BD))
        case .days30: (FeltColor.hex(0x8FD3B6), FeltColor.cream, FeltColor.hex(0x4BAE8A))
        case .days100: (FeltColor.yellow, FeltColor.orange, FeltColor.hex(0xFFD9C2))
        case .days365: (FeltColor.night, FeltColor.starlight, FeltColor.hex(0xD9B650))
        }
    }

    private func sun(_ star: MilestoneScene.Star) -> some View {
        let disc = CGRect(x: star.x - star.radius, y: star.y - star.radius, width: star.radius * 2, height: star.radius * 2)
        return ZStack {
            FeltPiece(path: Path(ellipseIn: disc), color: palette.sun)
            FeltStitch(path: Path(ellipseIn: disc.insetBy(dx: 22, dy: 22)), color: palette.stitch)
        }
    }

    /// Cinq étoiles à quatre branches, à l'écart du chiffre et de la lune.
    private var stars: some View {
        let centers: [CGPoint] = [CGPoint(x: 90, y: 90), CGPoint(x: 330, y: 64), CGPoint(x: 560, y: 116),
                                  CGPoint(x: 724, y: 70), CGPoint(x: 1010, y: 330)]
        let path = Path { path in
            for center in centers {
                for step in 0..<8 {
                    let angle = Double(step) * .pi / 4 - .pi / 2
                    let radius = step.isMultiple(of: 2) ? 22.0 : 8.5
                    let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
            }
        }
        return path.fill(FeltColor.starlight)
            .overlay { path.stroke(FeltColor.starlight, style: StrokeStyle(lineWidth: 6, lineJoin: .round)) }
    }

    // MARK: - Textes

    /// Sous un chiffre, « jours réguliers » ; sous l'anneau, le titre entier.
    private var headline: String {
        milestone.requiredDays == nil
            ? milestone.title
            : String(localized: "regular days", comment: "Caption under the big streak number")
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 10) {
            Spacer(minLength: 0)
            // Un titre long rétrécit, puis passe sur deux lignes : jamais coupé.
            ViewThatFits(in: .horizontal) {
                Text(verbatim: headline).font(CardFont.display(104)).tracking(-3).lineLimit(1).fixedSize()
                Text(verbatim: headline).font(CardFont.display(84)).tracking(-2).lineLimit(1).fixedSize()
                Text(verbatim: headline).font(CardFont.display(68)).tracking(-1).lineLimit(2).minimumScaleFactor(0.6)
            }
            .foregroundStyle(FeltColor.cream)
            HStack(alignment: .lastTextBaseline, spacing: 24) {
                Text(verbatim: milestone.subtitle)
                    .font(CardFont.text(36))
                    .foregroundStyle(FeltColor.caption)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Text(verbatim: "HydroBar").font(CardFont.display(36)).foregroundStyle(FeltColor.cream).fixedSize()
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 72)
        .padding(.bottom, 62)
        .frame(width: FeltCard.width, height: FeltCard.height, alignment: .bottomLeading)
    }
}
