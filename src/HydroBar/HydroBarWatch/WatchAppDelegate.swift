//
//  WatchAppDelegate.swift
//  HydroBarWatch
//
//  La session s'active au lancement, sans attendre d'écran : l'iPhone, Siri
//  et la complication réveillent l'app en arrière-plan.
//

import WatchKit

final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        PhoneLink.shared.activate()
    }

    func applicationDidBecomeActive() {
        PhoneLink.shared.appOpened()
    }

    /// Poignet baissé : l'app peut s'endormir avant que l'iPhone réponde.
    func applicationWillResignActive() {
        PhoneLink.shared.appLeaving()
    }

    func applicationDidEnterBackground() {
        PhoneLink.shared.appLeaving()
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            switch task {
            case let task as WKWatchConnectivityRefreshBackgroundTask:
                PhoneLink.shared.hold(task)
            case let task as WKSnapshotRefreshBackgroundTask:
                // L'image gardée par le système montre le total du jour.
                let calendar = Calendar.current
                let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date()).map(calendar.startOfDay)
                task.setTaskCompleted(restoredDefaultState: false, estimatedSnapshotExpiration: tomorrow, userInfo: nil)
            default:
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }
}
