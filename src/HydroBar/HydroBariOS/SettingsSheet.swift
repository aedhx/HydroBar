//
//  SettingsSheet.swift
//  HydroBariOS
//
//  Provisoire : le contenu arrive à la Task 5.
//

import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        NavigationStack {
            Form {}
                .navigationTitle(Text("Settings", comment: "Title for settings view"))
        }
    }
}
