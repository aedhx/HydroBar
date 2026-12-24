//
//  LandscapeText.swift
//  HydroBar
//
//  Les mots du paysage (spec 2026-12-23-paysage-feutrine-design.md § 3 et 7) :
//  un nom court par pièce, avec son article, et la phrase de VoiceOver.
//

import Foundation

enum LandscapeText {
    /// « le refuge » : se lit au milieu d'une phrase, d'où la minuscule. Deux
    /// lieux peuvent partager une pièce, donc un nom.
    static let names: [String: LocalizedStringResource] = [
        "summit": "the summit", "lake": "the lake", "forest": "the forest", "hut": "the mountain hut", "tent": "the tent",
        "path": "the path", "cloud": "the cloud", "tallFir": "the tall fir", "ridge": "the ridge", "campfire": "the campfire",
        "stream": "the stream", "bridge": "the bridge", "waterfall": "the waterfall", "larch": "the larch", "glacier": "the glacier",
        "balloon": "the hot-air balloon", "rowboat": "the rowboat", "ibex": "the ibex", "boulder": "the boulder",
        "signpost": "the signpost", "eagle": "the eagle", "cow": "the cow", "gentian": "the gentians", "backpack": "the backpack",
        "cableCar": "the cable car", "fence": "the fence", "marmot": "the marmot", "edelweiss": "the edelweiss",
        "lantern": "the lantern", "butterfly": "the butterfly", "flag": "the flag"
    ]

    static func name(_ piece: String) -> String? {
        names[piece].map { String(localized: $0) }
    }

    /// « la montagne le soir ». `nil` pour un lieu qui n'est pas encore dessiné.
    static func scene(_ scene: Landscape) -> String? {
        switch (scene.place, scene.light) {
        case (.mountain, .morning): String(localized: "the mountain in the morning", comment: "Felt landscape of the month: place and light")
        case (.mountain, .day): String(localized: "the mountain in the daytime", comment: "Felt landscape of the month: place and light")
        case (.mountain, .evening): String(localized: "the mountain in the evening", comment: "Felt landscape of the month: place and light")
        case (.garden, _), (.river, _), (.sea, _): nil
        }
    }

    /// « Paysage, décembre : la montagne le soir. 17 pièces. La dernière : le
    /// voilier. » Le mois est à part : « de avril » ne se dit pas.
    static func spoken(_ picture: LandscapePicture, month: Date, locale: Locale = .current, calendar: Calendar = .current) -> String {
        var style = Date.FormatStyle.dateTime.month(.wide).locale(locale)
        // Les scènes suivent les mois grégoriens, comme les clés de jour.
        style.calendar = DayKey.gregorian(like: calendar)
        style.timeZone = calendar.timeZone
        let monthName = month.formatted(style)
        var sentences: [String] = []
        if let place = scene(picture.scene) {
            sentences.append(String(localized: "Landscape, \(monthName): \(place).", comment: "VoiceOver; month name, then place and light"))
        }
        if let last = picture.sewn.last.flatMap(name) {
            sentences.append(String(localized: "\(picture.sewn.count) pieces.", comment: "VoiceOver; felt pieces sewn on the landscape this month"))
            sentences.append(String(localized: "The latest: \(last).", comment: "VoiceOver; the last felt piece sewn, with its article"))
        }
        return sentences.joined(separator: " ")
    }
}
