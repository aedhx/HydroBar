//
//  BackgroundRefresh.swift
//  HydroBariOS
//
//  Quand iOS réveille l'app en arrière-plan : prises ajoutées depuis un
//  widget, changement de jour, rappels reprogrammés. iOS décide du moment ;
//  on ne promet rien de plus précis.
//

import BackgroundTasks

enum BackgroundRefresh {
    static let identifier = "com.adxcool.HydroBar.refresh"

    /// Demande le prochain réveil, au plus tôt dans deux heures.
    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 2 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }
}
