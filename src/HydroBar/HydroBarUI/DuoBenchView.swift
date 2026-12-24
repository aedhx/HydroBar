//
//  DuoBenchView.swift
//  HydroBar
//
//  Les boutons du banc « À deux » : à la place de l'app sur iPhone, à la place
//  du contenu du popover sur Mac. Debug seulement, et jamais traduit.
//

#if DEBUG
import SwiftUI

struct DuoBenchView: View {
    @ObservedObject var bench: DuoBench

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(verbatim: "Banc « À deux »").font(.headline)
                button(DuoBench.Step.account.title) { await bench.run(.account) }
                button(DuoBench.Step.invite.title) { await bench.run(.invite) }
                button("Copier le lien", isOff: bench.link == nil) {
                    Pasteboard.text = bench.link?.absoluteString
                    bench.note("Lien copié")
                }
                button("Coller un lien") { bench.paste(Pasteboard.text) }
                button(DuoBench.Step.accept.title, isOff: bench.received == nil) { await bench.run(.accept) }
                ForEach([DuoBench.Step.read, .publish, .cheers, .subscribe, .leave, .removeGuest], id: \.self) { step in
                    button(step.title) { await bench.run(step) }
                }
                Divider()
                button("Copier le journal") { Pasteboard.text = bench.lines.joined(separator: "\n") }
                button("Effacer le journal") { bench.clearLog() }
                button("Fermer le banc") { bench.close() }
                Divider()
                if bench.isBusy { ProgressView() }
                // Le plus récent en haut : c'est ce que l'on vient de faire.
                ForEach(Array(bench.lines.enumerated().reversed()), id: \.offset) { _, line in
                    Text(verbatim: line).font(.footnote.monospaced()).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
        #if os(macOS)
        .frame(width: 340, height: 560)
        #endif
    }

    private func button(_ title: String, isOff: Bool = false, action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: { Text(verbatim: title).frame(maxWidth: .infinity) }
            .buttonStyle(.bordered)
            .disabled(bench.isBusy || isOff)
    }
}

@MainActor
private enum Pasteboard {
    #if os(iOS)
    static var text: String? {
        get { UIPasteboard.general.string }
        set { UIPasteboard.general.string = newValue }
    }
    #else
    static var text: String? {
        get { NSPasteboard.general.string(forType: .string) }
        set {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(newValue ?? "", forType: .string)
        }
    }
    #endif
}
#endif
