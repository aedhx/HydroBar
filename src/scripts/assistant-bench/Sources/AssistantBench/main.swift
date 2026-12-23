//
//  main.swift
//  assistant-bench
//
//  swift run AssistantBench : les tableaux des listes de mots.
//

for lot in Lot.allCases {
    let trials = lot.items.map(Trial.init)
    let table = switch lot {
    case .known, .fresh: Report.accuracy(trials)
    case .unavailable: Report.unavailable(trials)
    case .distress: Report.distress(trials)
    }
    print("\n### \(lot.rawValue) (\(trials.count))\n\n\(table)")
}
