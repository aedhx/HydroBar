//
//  PopoverMeasures.swift
//  HydroBarTests
//
//  Ce que la Feutrine coûte au popover : octets gardés, mémoire du processus,
//  temps de la première ouverture. À la demande : `TEST_RUNNER_HB_POPOVER=1
//  TEST_RUNNER_HB_CARDS_DIR=<dossier>`.
//

#if os(macOS)
import SwiftUI
import Testing
@testable import HydroBar

@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["HB_POPOVER"] != nil))
@MainActor struct PopoverMeasures {
    private var footprint: Double {
        var info = task_vm_info_data_t(), count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return Double(info.phys_footprint) / 1_000_000
    }

    /// `mesures.txt`, dans `HB_CARDS_DIR` : la console des tests ne remonte pas.
    private func write(_ line: String) {
        guard let folder = ProcessInfo.processInfo.environment["HB_CARDS_DIR"] else { return }
        let file = URL(fileURLWithPath: folder).appendingPathComponent("mesures.txt")
        let before = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        try? (before + line + "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    private func note(_ what: String) {
        func megabytes(_ bytes: Int) -> Double { Double(bytes / 10_000) / 100 }
        let reserve = FeltReserve.shared
        write("\(what) : réserve \(megabytes(reserve.weight)) Mo, vivantes \(megabytes(reserve.footprint)) Mo, processus \((footprint * 10).rounded() / 10) Mo")
    }

    /// Le même contrôleur que l'app, à l'échelle d'un écran Retina.
    @Test(arguments: ["glass", "felt"])
    func openAndClose(theme: String) async throws {
        UserDefaults.standard.set(theme, forKey: AppTheme.storageKey)
        AppNavigation.shared.popoverScreenHeight = 1600
        FeltReserve.shared.release()
        note("\(theme), avant")
        let controller = NSHostingController(rootView: MainView().environmentObject(SupportStore.shots).environment(\.displayScale, 2))
        controller.sizingOptions = .preferredContentSize
        for round in 1...2 {
            let start = ContinuousClock.now
            let screen = OffscreenWindow(controller: controller, size: CGSize(width: 320, height: 674), dark: false)
            screen.host.displayIfNeeded()
            write("\(theme), ouverture \(round) : \(ContinuousClock.now - start) sur le fil principal")
            try await screen.wait(.milliseconds(2500))
            note("\(theme), ouvert \(round)")
            AppNavigation.shared.requestView(.statistics)
            try await screen.wait(.milliseconds(2500))
            note("\(theme), statistiques \(round)")
            screen.window.appearance = NSAppearance(named: .darkAqua)
            try await screen.wait(.milliseconds(2500))
            note("\(theme), nuit \(round)")
            AppNavigation.shared.requestView(.main)
            try await screen.wait(.milliseconds(2500))
            screen.close()
            screen.window.contentViewController = nil
            try await Task.sleep(for: .milliseconds(1500))
            note("\(theme), fermé \(round)")
            FeltPopoverKeeper.shared.release()
            try await Task.sleep(for: .milliseconds(3000))
            note("\(theme), au repos \(round)")
        }
    }
}
#endif
