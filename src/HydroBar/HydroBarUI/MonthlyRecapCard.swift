//
//  MonthlyRecapCard.swift
//  HydroBar
//
//  Le bilan du mois en feutrine (spec Cartes en feutrine § 1.4), iPhone et
//  Mac : le mois, une goutte par jour écoulé, la moyenne, les jours à
//  l'objectif, les boissons et la série. Des valeurs, pas le manager.
//

import SwiftUI

/// Tout ce que la carte dit, prêt à dessiner. `Equatable` : la carte n'est
/// rendue en image que lorsqu'il change.
struct MonthlyRecap: Equatable {
    let monthName: String
    let drops: MonthDrops
    let average: String
    let averageCaption: String
    /// `nil` tant qu'aucun jour n'a atteint l'objectif : « 0 jour sur 14 »
    /// n'a rien à faire sur une carte à partager.
    var goalLine: String?
    /// La ligne des boissons, de la plus complète à la plus courte : la carte
    /// montre la première qui tient. Vide si le mois n'a vu que de l'eau.
    var drinksLines: [String] = []
    var streakLine: String?

    /// VoiceOver : le mois, la moyenne, les jours atteints s'il y en a.
    var spoken: String {
        [monthName, "\(average) \(averageCaption)", goalLine].compactMap(\.self).joined(separator: ", ")
    }

    static func goalLine(goalDays: Int, trackedDays: Int) -> String? {
        guard goalDays > 0 else { return nil }
        return String(localized: "Goal reached \(goalDays) of \(trackedDays) days",
                      comment: "Monthly recap; goal days out of tracked days")
    }

    /// « Décembre » : le nom seul du mois, avec sa majuscule de titre.
    /// - Parameter calendar: celui qui borne le bilan, pas forcément le
    ///   grégorien : le nom et les gouttes parlent du même mois.
    static func monthName(_ month: Date, locale: Locale = .current, calendar: Calendar = .current) -> String {
        var style = Date.FormatStyle.dateTime.month(.wide).locale(locale)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        let name = month.formatted(style)
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }

    /// « Eau 80 % · Café 15 % · Thé 5 % », puis la même ligne où la dernière
    /// boisson nommée passe dans « Autres », et ainsi de suite jusqu'à une
    /// seule. `name(nil)` : « Autres ».
    static func drinksLines(_ parts: [DrinkBreakdown.SharePart], name: (String?) -> String) -> [String] {
        guard !parts.isEmpty else { return [] }
        let named = parts.filter { $0.drinkID != nil }
        return (1...max(named.count, 1)).reversed().map { count in
            let kept = Array(named.prefix(count))
            let others = parts.count > kept.count
                ? [DrinkBreakdown.SharePart(drinkID: nil, percent: parts.map(\.percent).reduce(0, +) - kept.map(\.percent).reduce(0, +))]
                : []
            // Nom puis part, dans toutes les langues : « Café 15 % ».
            return (kept + others).map { name($0.drinkID) + " " + DrinkBreakdown.percentText($0.percent) }
                .joined(separator: " · ")
        }
    }
}

struct MonthlyRecapCard: View {
    let recap: MonthlyRecap

    /// La vague passe devant la goutte de l'icône : sous elle, il n'y a que du
    /// texte. Les quatre lignes tiennent entre sa couture et le bas.
    static let sea = FeltWave(baseline: 985, amplitude: 16, wavelength: 150, phase: 0.4)

    var body: some View {
        ZStack {
            FeltPiece(path: Path(CGRect(origin: .zero, size: FeltCard.size)), color: FeltColor.yellow, shadowRadius: 0)
            calendar
            if let mascot = recap.drops.mascotFrame { FeltMascot(frame: mascot) }
            FeltWaveView(wave: Self.sea, color: FeltColor.navy, stitch: FeltColor.blueStitch)
            title
            words
        }
    }

    private var title: some View {
        Text(verbatim: recap.monthName)
            .font(CardFont.display(150))
            .tracking(-3)
            .foregroundStyle(FeltColor.navy)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(.horizontal, 66)
            .frame(width: FeltCard.width, height: 170, alignment: .leading)
            .position(x: FeltCard.width / 2, y: 138)
    }

    // MARK: - Calendrier

    /// Trois couches : les orange, les claires, puis l'eau des bleues, coupée
    /// à la part atteinte.
    private var calendar: some View {
        ZStack {
            FeltPiece(path: outline { $0 == .reached }, color: FeltColor.orange, shadowRadius: 8, shadowOffset: 3)
            FeltPiece(path: outline { $0 != .reached }, color: FeltColor.paleBlue, shadowRadius: 8, shadowOffset: 3)
            FeltPiece(path: water, color: FeltColor.water, shadowRadius: 3, shadowOffset: -1)
        }
    }

    private func outline(_ matches: (MonthDrops.Level) -> Bool) -> Path {
        Path { path in
            for drop in recap.drops.drops where matches(drop.level) {
                path.addPath(Self.dropShape(in: recap.drops.frame(of: drop).cgRect))
            }
        }
    }

    private var water: Path {
        Path { path in
            for drop in recap.drops.drops {
                guard case .partial(let share) = drop.level else { continue }
                let frame = recap.drops.frame(of: drop).cgRect
                let level = CGRect(x: frame.minX, y: frame.maxY - frame.height * share,
                                   width: frame.width, height: frame.height * share)
                path.addPath(Self.dropShape(in: frame).intersection(Path(level)))
            }
        }
    }

    /// La goutte des maquettes : un ventre rond, une pointe douce.
    static func dropShape(in frame: CGRect) -> Path {
        let radius = frame.width / 2
        let x = frame.midX
        let y = frame.minY + radius * 1.45
        return Path { path in
            path.move(to: CGPoint(x: x, y: y - radius * 1.45))
            path.addCurve(to: CGPoint(x: x + radius, y: y + radius * 0.3),
                          control1: CGPoint(x: x + radius * 0.35, y: y - radius * 1.1),
                          control2: CGPoint(x: x + radius, y: y - radius * 0.2))
            path.addArc(center: CGPoint(x: x, y: y + radius * 0.3), radius: radius,
                        startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            path.addCurve(to: CGPoint(x: x, y: y - radius * 1.45),
                          control1: CGPoint(x: x - radius, y: y - radius * 0.2),
                          control2: CGPoint(x: x - radius * 0.35, y: y - radius * 1.1))
            path.closeSubpath()
        }
    }

    // MARK: - Textes

    private var words: some View {
        VStack(alignment: .leading, spacing: 6) {
            Spacer(minLength: 0)
            // Le montant et sa légende rétrécissent ensemble : jamais coupés.
            ViewThatFits(in: .horizontal) {
                average(118, caption: 46).fixedSize()
                average(100, caption: 40).fixedSize()
                average(84, caption: 34).minimumScaleFactor(0.5)
            }
            .foregroundStyle(FeltColor.cream)
            .lineLimit(1)
            if let goalLine = recap.goalLine { line(goalLine, color: FeltColor.goalLine) }
            if !recap.drinksLines.isEmpty { drinks }
            HStack(alignment: .lastTextBaseline, spacing: 24) {
                if let streak = recap.streakLine { line(streak, color: FeltColor.caption) }
                Spacer(minLength: 0)
                Text(verbatim: "HydroBar").font(CardFont.display(36)).foregroundStyle(FeltColor.cream).fixedSize()
            }
        }
        .padding(.horizontal, 70)
        .padding(.bottom, 50)
        .frame(width: FeltCard.width, height: FeltCard.height, alignment: .bottomLeading)
    }

    private func average(_ size: CGFloat, caption: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(verbatim: recap.average).font(CardFont.display(size)).tracking(-size / 30)
            Text(verbatim: recap.averageCaption).font(CardFont.display(caption)).tracking(-1)
        }
    }

    /// Des noms de boissons perso peuvent dépasser même à la plus petite
    /// échelle : la carte passe alors à une ligne qui en nomme moins. Trois
    /// essais écrits en dur (`shareLimit`) : `ViewThatFits` plante sur un `ForEach`.
    private var drinks: some View {
        ViewThatFits(in: .horizontal) {
            drinks(0)
            drinks(1)
            drinks(2)
        }
    }

    private func drinks(_ index: Int) -> some View {
        ShrinkingLine { line(recap.drinksLines[min(index, recap.drinksLines.count - 1)], color: FeltColor.caption) }
    }

    /// La plus petite échelle d'une ligne de texte.
    static let smallestScale = 0.5

    private func line(_ text: String, color: Color) -> some View {
        Text(verbatim: text)
            .font(CardFont.text(35))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(Self.smallestScale)
    }
}

/// Une ligne qui annonce à `ViewThatFits` sa largeur à la plus petite échelle,
/// et non sa largeur entière : elle convient tant qu'elle peut rétrécir sans
/// être coupée.
private struct ShrinkingLine: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        guard let line = subviews.first else { return .zero }
        var size = line.sizeThatFits(proposal)
        // Un rien au-dessus de l'échelle : l'arrondi des glyphes ne coupe pas la fin.
        if proposal.width == nil { size.width *= MonthlyRecapCard.smallestScale + 0.01 }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
