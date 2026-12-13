import SwiftUI

struct TodayView: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        ProgressRingView(manager: manager)
    }
}
