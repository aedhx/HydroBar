//
//  DashboardPage.swift
//  HydroBariOS
//
//  Page 2 du pager (spec § 5) : titre en Bricolage puis le tableau de bord,
//  sur le fond d'écran posé derrière le pager. Défilement vertical ; le
//  geste horizontal reste au pager. Le détail d'un jour s'ouvre en feuille.
//

import SwiftUI

/// Jour ouvert en feuille : `sheet(item:)` veut un `Identifiable`.
struct OpenedDay: Identifiable {
    let date: Date
    var id: Date { date }
}

struct DashboardPage: View {
    @ObservedObject var manager: HydrationManager
    @State private var openedDay: OpenedDay?

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Dashboard", comment: "Title of the iPhone dashboard page")
                        .font(BrandFonts.display(28, relativeTo: .largeTitle))
                        .foregroundStyle(Brand.labelOnDark)
                        .accessibilityAddTraits(.isHeader)
                    StatisticsView(manager: manager) { openedDay = OpenedDay(date: $0) }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .modifier(DashboardFoot())
            #if DEBUG
            .task { await applyDebugArguments(reader) }
            #endif
        }
        .sheet(item: $openedDay) { opened in
            DayDetailSheet(manager: manager, day: opened.date)
        }
    }

    #if DEBUG
    /// Captures : `-HBStatsAnchor calendar|habits|always` fait défiler la page ;
    /// `-HBDayDetail -N` ouvre le jour d'il y a N jours.
    private func applyDebugArguments(_ reader: ScrollViewProxy) async {
        let arguments = ProcessInfo.processInfo.arguments
        try? await Task.sleep(for: .seconds(1))
        switch DashboardDebug.value(after: "-HBStatsAnchor", in: arguments) {
        case "calendar": reader.scrollTo(StatisticsView.calendarAnchor, anchor: .top)
        case "habits": reader.scrollTo(StatisticsView.habitsAnchor, anchor: .top)
        case "always": reader.scrollTo(StatisticsView.alwaysAnchor, anchor: .top)
        default: break
        }
        let calendar = Calendar.current
        if let offset = DashboardDebug.dayOffset(arguments: arguments),
           let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: Date())) {
            openedDay = OpenedDay(date: day)
        }
    }
    #endif
}

/// Le bas de la page, au-dessus des points. Verre : la page s'arrête à eux.
/// Feutrine : une carte coupée net s'y verrait ; elle passe dessous et se fond dans le ciel.
private struct DashboardFoot: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    /// Le fondu, au-dessus de la place des points.
    private static let fade: CGFloat = 26

    func body(content: Content) -> some View {
        if isFelt {
            content
                .contentMargins(.bottom, PageDots.height, for: .scrollContent)
                .overlay(alignment: .bottom) {
                    Color.clear
                        .frame(height: PageDots.height + Self.fade)
                        // Jusqu'au bord de l'écran : la page défile aussi sous la barre d'accueil.
                        .background {
                            FeltCloth(\.sky)
                                .mask {
                                    VStack(spacing: 0) {
                                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                                            .frame(height: Self.fade)
                                        Color.black
                                    }
                                }
                                .ignoresSafeArea(edges: .bottom)
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        } else {
            content.padding(.bottom, PageDots.height)
        }
    }
}

/// Indicateur de page discret, en bas, au-dessus du bord de la vitre.
/// VoiceOver : « Page 1 sur 2 », réglable par balayage vertical.
struct PageDots: View {
    /// La place que chaque page lui laisse en bas.
    static let height: CGFloat = 19
    let count: Int
    @Binding var selection: Int
    /// Sous la Feutrine : clairs sur la mer d'Aujourd'hui, à l'encre sur le feutre uni.
    let isOnSea: Bool
    @Environment(\.isFelt) private var isFelt

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<count, id: \.self) { index in
                Circle()
                    .fill((isOnSea ? Brand.labelOnWater : Brand.labelOnDark).opacity(index == selection ? 0.95 : 0.35))
                    .frame(width: 7, height: 7)
                    // Sous le Verre, la valeur ne bouge jamais : rien n'est animé, rien n'est coupé.
                    .animation(.easeOut(duration: 0.25), value: isFelt && isOnSea)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: String(format: String(localized: "Page %lld of %lld",
                                                                 comment: "VoiceOver: page indicator of the iPhone pager"),
                                                  selection + 1, count)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: selection = min(selection + 1, count - 1)
            case .decrement: selection = max(selection - 1, 0)
            @unknown default: break
            }
        }
    }
}
