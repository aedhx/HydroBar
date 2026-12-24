//
//  AdaptiveGoalSettingsForm.swift
//  HydroBariOS
//
//  Réglages › Objectif adaptatif (spec Santé § 4.3) : Sport et Chaleur,
//  éteints par défaut. Montants et seuils non réglables en v1. Profil
//  médical : les deux interrupteurs sont remplacés par un rappel ; coupé
//  depuis un autre appareil : par une note neutre.
//

import SwiftUI
import UIKit

struct AdaptiveGoalSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    @ObservedObject private var heatService = HeatService.shared
    @AppStorage(DeviceOnlyKeys.adaptiveSport) private var sport = false
    @AppStorage(DeviceOnlyKeys.adaptiveHeat) private var heat = false

    var body: some View {
        SettingsForm {
            if manager.isMedicalProfile {
                Section {
                    Text("Follow your doctor's goal.", comment: "Adaptive goal settings with a medical reason")
                } footer: {
                    Text("With a medical reason, HydroBar never changes your goal on its own.",
                         comment: "Adaptive goal settings footer with a medical reason")
                }
            } else if manager.showsSuggestionsOffNote {
                Section {
                    Text("Goal suggestions are off.", comment: "Adaptive goal settings, turned off from another device; never say why")
                } footer: {
                    Text("To turn them back on, choose another answer for “Why HydroBar” in Settings › Hydration.",
                         comment: "Adaptive goal settings footer when suggestions are off; quotes the “Why HydroBar” picker label")
                }
            } else {
                sportSection
                heatSection
            }
        }
        .navigationTitle(Text("Adaptive Goal", comment: "Settings section: adaptive goal"))
    }

    private var sportSection: some View {
        Section {
            Toggle(isOn: Binding(get: { sport }, set: setSport)) {
                Text("Exercise", comment: "Toggle: goal bonus after workouts")
                Text(verbatim: String(format: String(localized: """
                                                     About %@ more per hour of exercise from 20 minutes, \
                                                     %@ per hour of walking or hiking from 45 minutes.
                                                     """,
                                                     comment: "Exercise bonus explanation; %@ are amounts"),
                                      manager.displayValue(for: GoalBonus.sportMlPerHour),
                                      manager.displayValue(for: GoalBonus.walkingMlPerHour)))
                    .toggleNote()
            }
            .disabled(!HealthAccess.isAvailable)
            if !HealthAccess.isAvailable {
                Text("Health isn't available in this version of HydroBar.",
                     comment: "Health settings footer in builds without HealthKit")
                    .settingsNote()
            }
        } footer: {
            Text(verbatim: String(format: String(localized: "HydroBar suggests, you decide: nothing changes without a tap. Up to %@ a day.",
                                                 comment: "Adaptive goal footer; %@ is the daily cap"),
                                  manager.displayValue(for: GoalBonus.capMl)))
        }
    }

    private var heatSection: some View {
        Section {
            Toggle(isOn: Binding(get: { heat }, set: setHeat)) {
                Text("Heat", comment: "Toggle: goal bonus on hot days")
                Text(verbatim: String(format: String(localized: """
                                                     %1$@ from %2$@, %3$@ from %4$@. \
                                                     HydroBar uses your approximate location once a day and never stores it.
                                                     """,
                                                     comment: "Heat bonus explanation; amounts and temperatures"),
                                      "+" + manager.displayValue(for: GoalBonus.warmBonusMl),
                                      GoalBonus.temperatureText(celsius: Double(GoalBonus.warmCelsius)),
                                      "+" + manager.displayValue(for: GoalBonus.hotBonusMl),
                                      GoalBonus.temperatureText(celsius: Double(GoalBonus.hotCelsius))))
                    .toggleNote()
            }
            .disabled(!HeatService.isAvailable)
            if heat && heatService.isDenied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Location is turned off for HydroBar in Settings.",
                         comment: "Shown when the heat bonus is on but location access is denied")
                        .foregroundStyle(SettingsWarningStyle())
                }
            }
            if !HeatService.isAvailable {
                Text("Weather isn't available in this version of HydroBar.",
                     comment: "Adaptive goal settings in builds without WeatherKit")
                    .settingsNote()
            }
        } footer: {
            WeatherAttributionView(showsFallback: HeatService.isAvailable)
        }
    }

    /// Sport demande la lecture des entraînements au moment où on l'active.
    private func setSport(_ isOn: Bool) {
        guard isOn else {
            sport = false
            WorkoutObserver.shared.updateObservation()
            GoalBonusCenter.shared.update()
            return
        }
        Task {
            sport = await HealthAccess.requestWorkoutAccess()
            if sport { TodayLayout.reveal(.bonus, in: .standard) }
            WorkoutObserver.shared.updateObservation()
            await GoalBonusCenter.shared.refresh()
        }
    }

    /// Chaleur demande la position « Quand l'app est active », en précision
    /// réduite. Le cache du jour est vidé : la météo est relue tout de suite.
    private func setHeat(_ isOn: Bool) {
        heat = isOn
        if isOn { TodayLayout.reveal(.bonus, in: .standard) }
        UserDefaults.standard.removeObject(forKey: DeviceOnlyKeys.heatCache)
        if isOn { heatService.requestAuthorization() }
        Task { await GoalBonusCenter.shared.refresh() }
    }
}

#Preview {
    NavigationStack { AdaptiveGoalSettingsForm(manager: .shared) }
}
