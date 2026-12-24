//
//  ReadOnlyNotice.swift
//  HydroBar
//
//  Le journal vient d'une version plus récente (spec § 4), ou ne se lit pas
//  pour l'instant : rien ne s'enregistre. On le dit au-dessus des touches plutôt que d'ignorer les
//  taps sans explication.
//

import SwiftUI

struct ReadOnlyNotice: View {
    /// Le fichier existe mais ne se lit pas ; sinon, il est trop récent.
    var isUnavailable = false

    /// L'avis du moment ; nil quand le journal s'écrit : aucun des deux n'est alors vrai.
    static func current(_ manager: HydrationManager) -> ReadOnlyNotice? {
        manager.isLogReadOnly ? ReadOnlyNotice(isUnavailable: !manager.isJournalAvailable) : nil
    }

    static func message(isUnavailable: Bool) -> String {
        isUnavailable
            ? String(localized: "HydroBar can't read your log right now. Logging will resume as soon as it can.",
                     comment: "Notice when the log file exists but cannot be read for now")
            : String(localized: "This data comes from a newer version of HydroBar. Update HydroBar on this device to keep logging.",
                     comment: "Notice when the intake log was written by a newer version")
    }

    var body: some View {
        Label {
            Text(verbatim: Self.message(isUnavailable: isUnavailable))
        } icon: {
            Image(systemName: isUnavailable ? "exclamationmark.triangle" : "arrow.down.app")
        }
        #if os(iOS)
        .font(BrandFonts.text(14, weight: .medium, relativeTo: .footnote))
        .foregroundStyle(Brand.labelOnDark)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(.plate, tint: .raised)
        #else
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        #endif
        .accessibilityElement(children: .combine)
    }
}
