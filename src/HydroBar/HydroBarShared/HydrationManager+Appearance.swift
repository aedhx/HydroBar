//
//  HydrationManager+Appearance.swift
//  HydroBarShared
//
//  Apparence du pack Soutien : choix enregistrés et choix effectifs (spec § 5.5).
//  Un choix verrouillé reste enregistré : l'app affiche l'élément par défaut,
//  et un nouvel achat retrouve le choix.
//

import Foundation

extension HydrationManager {
    var ringTheme: RingTheme {
        get { RingTheme(storedValue: ringThemeRaw) }
        set { objectWillChange.send(); ringThemeRaw = newValue.rawValue; writeWidgetSnapshot() }
    }

    var wallpaperStyle: WallpaperStyle {
        get { WallpaperStyle(storedValue: wallpaperStyleRaw) }
        set { objectWillChange.send(); wallpaperStyleRaw = newValue.rawValue }
    }

    var effectiveRingTheme: RingTheme { SupportPack.effective(ringTheme, unlocked: supportUnlocked) }
    var effectiveWallpaper: WallpaperStyle { SupportPack.effective(wallpaperStyle, unlocked: supportUnlocked) }

    /// Jours avec au moins une prise, aujourd'hui compris (mention unique quand
    /// la série est masquée). Aujourd'hui compte sur `currentMl`, qui inclut un
    /// appui « Hold to Add » en cours, pas encore dans le journal.
    var daysWithIntake: Int {
        let calendar = Calendar.current
        let pastDays = historyEntries.filter {
            $0.amountMl > 0 && !calendar.isDateInToday($0.date)
        }.count
        return pastDays + (currentMl > 0 ? 1 : 0)
    }
}
