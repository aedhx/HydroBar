//
//  AnswerDeadline.swift
//  HydroBarCore
//
//  Une réponse avant l'heure, ou rien. Un groupe de tâches attendrait un
//  modèle qui n'écoute pas l'annulation ; ici, la réponse part sans lui.
//

import Foundation

final class AnswerDeadline<Answer: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Answer?, Never>?
    private var tasks: [Task<Void, Never>] = []
    /// La première issue, seule retenue ; elle peut arriver avant `start`.
    private var outcome: Answer??

    static func first(within limit: Duration, _ work: @escaping @Sendable () async throws -> Answer?) async -> Answer? {
        let deadline = AnswerDeadline()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                deadline.start(continuation, [
                    Task { deadline.finish(try? await work()) },
                    Task {
                        // Annulé : l'autre a déjà répondu.
                        guard (try? await Task.sleep(for: limit)) != nil else { return }
                        deadline.finish(nil)
                    },
                ])
            }
        } onCancel: {
            deadline.finish(nil)
        }
    }

    private func start(_ continuation: CheckedContinuation<Answer?, Never>, _ tasks: [Task<Void, Never>]) {
        lock.lock()
        let outcome = self.outcome
        if outcome == nil { (self.continuation, self.tasks) = (continuation, tasks) }
        lock.unlock()
        guard let outcome else { return }
        tasks.forEach { $0.cancel() }
        continuation.resume(returning: outcome)
    }

    private func finish(_ answer: Answer?) {
        lock.lock()
        let (continuation, tasks) = (self.continuation, self.tasks)
        (self.continuation, self.tasks) = (nil, [])
        if outcome == nil { outcome = .some(answer) }
        lock.unlock()
        tasks.forEach { $0.cancel() }
        continuation?.resume(returning: answer)
    }
}
