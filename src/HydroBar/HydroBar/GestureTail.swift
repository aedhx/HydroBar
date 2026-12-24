//
//  GestureTail.swift
//  HydroBar
//
//  « Demander » se ferme sous le geste qui vient d'ajouter, et ce qu'il
//  couvrait est aussitôt sous le pointeur et sous la touche Entrée. La fin de
//  ce geste (double clic, touche tenue ou répétée) n'atteint donc plus rien :
//  jusqu'à ce qu'il soit relâché, puis la durée d'un double clic.
//

import AppKit

/// Ce que le geste peut encore envoyer. Pur.
struct GestureTail: Equatable {
    enum Input: Equatable {
        /// `rank` : 2 pour le second clic d'un double clic.
        case mouseDown(rank: Int), mouseUp
        case returnDown(isRepeat: Bool), returnUp
    }

    /// La durée d'un double clic, réglée dans macOS.
    let interval: TimeInterval
    private var until: Date
    private var isReturnDown: Bool
    private var isMouseDown = false

    /// - Parameter isReturn: ajouté à la touche Entrée, encore enfoncée ; sinon d'un clic, déjà relâché.
    init(isReturn: Bool, at now: Date, interval: TimeInterval) {
        self.interval = interval
        until = now.addingTimeInterval(interval)
        isReturnDown = isReturn
    }

    /// Le geste est fini : plus rien à retenir.
    func isOver(at now: Date) -> Bool { !isReturnDown && !isMouseDown && now >= until }

    /// - Returns: vrai si l'événement appartient encore au geste : il ne va nulle part.
    mutating func swallows(_ input: Input, at now: Date) -> Bool {
        switch input {
        case .mouseDown(let rank):
            guard rank > 1 || now < until else { return false }
            isMouseDown = true
            return true
        case .mouseUp:
            guard isMouseDown else { return false }
            isMouseDown = false
            until = now.addingTimeInterval(interval)
            return true
        case .returnDown(let isRepeat):
            guard isRepeat || now < until else { return false }
            isReturnDown = true
            return true
        case .returnUp:
            guard isReturnDown else { return false }
            isReturnDown = false
            until = now.addingTimeInterval(interval)
            return true
        }
    }
}

/// Écoute la fenêtre le temps du geste, puis se retire.
@MainActor
final class GestureTailMonitor {
    static let shared = GestureTailMonitor()

    private var tail: GestureTail?
    private weak var window: NSWindow?
    private var monitor: Any?

    private init() {}

    /// À appeler depuis l'action du geste lui-même. Échap et VoiceOver n'en laissent pas.
    func begin(after event: NSEvent? = NSApp.currentEvent) {
        stop()
        guard let event else { return }
        let isReturn: Bool
        switch event.type {
        case .leftMouseDown, .leftMouseUp: isReturn = false
        case .keyDown where event.isReturnKey: isReturn = true
        default: return
        }
        tail = GestureTail(isReturn: isReturn, at: Date(), interval: NSEvent.doubleClickInterval)
        window = event.window ?? NSApp.keyWindow
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .keyDown, .keyUp]) { [weak self] event in
            guard let self, self.swallows(event) else { return event }
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        (monitor, tail, window) = (nil, nil, nil)
    }

    func swallows(_ event: NSEvent) -> Bool {
        guard var tail, let input = GestureTail.Input(event), window == nil || event.window == nil || event.window === window else { return false }
        let now = Date()
        // La première action après le geste passe, et l'écoute s'arrête.
        guard !tail.isOver(at: now) || input.belongsToARunningGesture else {
            stop()
            return false
        }
        let isSwallowed = tail.swallows(input, at: now)
        self.tail = tail
        return isSwallowed
    }
}

private extension GestureTail.Input {
    init?(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: self = .mouseDown(rank: event.clickCount)
        case .leftMouseUp: self = .mouseUp
        case .keyDown where event.isReturnKey: self = .returnDown(isRepeat: event.isARepeat)
        case .keyUp where event.isReturnKey: self = .returnUp
        default: return nil
        }
    }

    /// Troisième clic d'affilée, ou touche encore tenue : le même geste, si lent soit-il.
    var belongsToARunningGesture: Bool {
        switch self {
        case .mouseDown(let rank): rank > 1
        case .returnDown(let isRepeat): isRepeat
        case .mouseUp, .returnUp: false
        }
    }
}

private extension NSEvent {
    /// Retour, ou Entrée du pavé numérique.
    var isReturnKey: Bool { keyCode == 36 || keyCode == 76 }
}
