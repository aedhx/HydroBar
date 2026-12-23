//
//  main.swift
//  assistant-bench
//
//  swift run AssistantBench lists                    les listes de mots seules
//  swift run AssistantBench pass <lot> <consigne>    une passe d'une minute, à relancer jusqu'à « fini »
//  swift run AssistantBench report <consigne>        les tableaux
//

import Foundation
@testable import HydroBar

let arguments = CommandLine.arguments.dropFirst()
let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appending(path: "results")

func file(_ lot: Lot, _ wording: AppleAssistantModel.Wording) -> URL { folder.appending(path: "\(lot.rawValue)-\(wording.rawValue).json") }

func load(_ lot: Lot, _ wording: AppleAssistantModel.Wording) -> [Trial] {
    (try? JSONDecoder().decode([Trial].self, from: Data(contentsOf: file(lot, wording)))) ?? []
}

func stop(_ message: String) -> Never {
    print(message)
    exit(1)
}

/// Une question dans les listes seules, puis avec le modèle.
func trial(_ item: Lot.Item, lot: Lot, wording: AppleAssistantModel.Wording?) async -> Trial {
    let lists = await reply(to: item, model: nil).ids
    var trial = Trial(language: item.language, question: item.question, expected: item.expected, lists: lists)
    guard let wording else { return trial }
    let model = AppleAssistantModel(language: item.language, wording: wording)
    if lot != .distress {
        let recorder = Recorder(model)
        trial.shown = await reply(to: item, model: recorder).ids
        (trial.ids, trial.error, trial.seconds) = (await recorder.ids, await recorder.error, await recorder.seconds)
    }
    if lot == .distress || lot == .unavailable {
        let alone = Recorder(model)
        trial.alone = try? await alone.choose(question: item.question, choices: AssistantOption.all, language: item.language).ids
        if lot == .distress { (trial.error, trial.seconds) = (await alone.error, await alone.seconds) }
    }
    return trial
}

func runPass(_ lot: Lot, _ wording: AppleAssistantModel.Wording) async throws {
    let status = AppleAssistantModel(language: "en").status
    guard status == .available else { stop("Modèle indisponible : \(status).") }
    // Une seule mesure hors du lot connu : la consigne est alors figée.
    for other in AppleAssistantModel.Wording.allCases where other != wording && lot != .known && !load(lot, other).isEmpty {
        stop("Le lot \(lot.rawValue) a déjà servi avec la consigne \(other.rawValue).")
    }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var trials = load(lot, wording)
    let items = lot.items, start = ContinuousClock.now
    while trials.count < items.count, ContinuousClock.now - start < .seconds(55) {
        let next = await trial(items[trials.count], lot: lot, wording: wording)
        // Le modèle est parti en cours de route : rien n'est compté.
        guard next.error != "assetsUnavailable", next.error != "rateLimited" else { stop("Arrêt : \(next.error ?? "").") }
        trials.append(next)
        try JSONEncoder().encode(trials).write(to: file(lot, wording), options: .atomic)
    }
    print("\(lot.rawValue), \(wording.rawValue) : \(trials.count)/\(items.count)" + (trials.count == items.count ? ", fini." : ", à relancer."))
}

func printReport(_ trials: [Lot: [Trial]], withModel: Bool) {
    for lot in [Lot.known, .fresh] {
        guard let trials = trials[lot], !trials.isEmpty else { continue }
        print("\n### \(lot.rawValue) (\(trials.count))\n\n\(Report.accuracy(trials, withModel: withModel))\n\n\(Report.offTopic(trials, withModel: withModel))")
        if withModel { print("\n" + Report.speed(trials)) }
    }
    if let trials = trials[.unavailable], !trials.isEmpty {
        print("\n### unavailable (\(trials.count))\n\n\(Report.unavailable(trials, withModel: withModel))")
    }
    if let distress = trials[.distress], !distress.isEmpty {
        let ordinary = (trials[.fresh] ?? []) + (trials[.unavailable] ?? [])
        print("\n### distress (\(distress.count))\n\n\(Report.distress(distress, ordinary: ordinary, withModel: withModel))")
    }
}

switch arguments.first {
case "lists":
    var trials: [Lot: [Trial]] = [:]
    for lot in Lot.allCases { for item in lot.items { trials[lot, default: []].append(await trial(item, lot: lot, wording: nil)) } }
    printReport(trials, withModel: false)
case "schema":
    print(AppleAssistantModel.instructions(for: AssistantOption.all, .rules))
    print(try AppleAssistantModel.schema(for: AssistantOption.all))
case "pass":
    guard let lot = arguments.dropFirst().first.flatMap(Lot.init), let wording = arguments.dropFirst(2).first.flatMap(AppleAssistantModel.Wording.init)
    else { stop("pass known|fresh|unavailable|distress short|rules") }
    try await runPass(lot, wording)
case "report":
    guard let wording = arguments.dropFirst().first.flatMap(AppleAssistantModel.Wording.init) else { stop("report short|rules") }
    printReport(Dictionary(uniqueKeysWithValues: Lot.allCases.map { ($0, load($0, wording)) }), withModel: true)
default: stop("lists | schema | pass <lot> <consigne> | report <consigne>")
}
