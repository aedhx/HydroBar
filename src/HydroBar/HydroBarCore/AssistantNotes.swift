//
//  AssistantNotes.swift
//  HydroBarCore
//
//  Tout ce que le modèle de langue a le droit de savoir : les chiffres déjà
//  calculés et quelques fiches. Sa réponse est comparée à ce même texte
//  (AnswerCheck). Rien n'est affiché ni gardé.
//

import Foundation

/// Chiffres déjà arrondis et mis en forme dans l'unité de la personne.
struct AssistantFigures: Equatable, Sendable {
    /// `weekTotal` : les 7 derniers jours, aujourd'hui compris (`HydrationStats.total(lastDays: 7)`).
    var today, goal, remaining, yesterday, weekTotal, dailyAverage: String
    var streakDays: Int
    /// Aujourd'hui, estimée ; nil : aucune boisson caféinée notée.
    var caffeineMg: Int?
    /// Le jour de la semaine où l'on boit le plus, en toutes lettres.
    var bestWeekday: String?
}

struct AssistantNotes: Equatable, Sendable {
    let figures: AssistantFigures
    let cards: [KnowledgeCard.ID]
    /// Langue de l'app.
    let language: String

    /// Les lignes données au modèle, dans la langue de la personne.
    var text: String {
        Self.text(figures: figures, cards: cards.compactMap(KnowledgeCard.card).map { ($0.title, $0.answer) }, language: language)
    }

    static func text(figures: AssistantFigures, cards: [(title: String, answer: String)], language: String) -> String {
        let labels = labels[AssistantText.baseLanguage(language)] ?? english
        var lines = [
            (labels.today, figures.today), (labels.goal, figures.goal), (labels.remaining, figures.remaining), (labels.yesterday, figures.yesterday),
            (labels.week, figures.weekTotal), (labels.average, figures.dailyAverage), (labels.streak, "\(figures.streakDays) \(labels.days)"),
        ].map { "\($0.0): \($0.1)" }
        if let caffeine = figures.caffeineMg { lines.append("\(labels.caffeine): \(caffeine) mg") }
        if let weekday = figures.bestWeekday { lines.append("\(labels.bestDay): \(weekday)") }
        return (lines + cards.map { "\($0.title) \($0.answer)" }).joined(separator: "\n")
    }

    // MARK: Intitulés

    /// Jamais affichés : ils ne servent qu'au modèle et au contrôle. Le mot
    /// « aujourd'hui » ou « hier » y rattache un chiffre à son jour.
    private struct Labels {
        let today, goal, remaining, yesterday, week, average, streak, days, caffeine, bestDay: String
    }

    private static let english = Labels(
        today: "Drunk today", goal: "Daily goal", remaining: "Left to drink today", yesterday: "Drunk yesterday", week: "Total of the last 7 days",
        average: "Average per day", streak: "Current streak", days: "days", caffeine: "Caffeine today, estimated", bestDay: "Weekday with the most drinks")

    private static let labels: [String: Labels] = [
        "en": english,
        "fr": Labels(
            today: "Bu aujourd'hui", goal: "Objectif par jour", remaining: "Reste à boire aujourd'hui", yesterday: "Bu hier",
            week: "Total sur 7 jours", average: "Moyenne par jour", streak: "Série en cours", days: "jours",
            caffeine: "Caféine aujourd'hui, estimée", bestDay: "Jour de la semaine où l'on boit le plus"),
        "de": Labels(
            today: "Heute getrunken", goal: "Tagesziel", remaining: "Heute noch offen", yesterday: "Gestern getrunken",
            week: "Summe der letzten 7 Tage", average: "Durchschnitt pro Tag", streak: "Aktuelle Serie", days: "Tage",
            caffeine: "Koffein heute, geschätzt", bestDay: "Wochentag mit den meisten Getränken"),
        "es": Labels(
            today: "Bebido hoy", goal: "Objetivo diario", remaining: "Falta por beber hoy", yesterday: "Bebido ayer",
            week: "Total de los últimos 7 días", average: "Media por día", streak: "Racha actual", days: "días",
            caffeine: "Cafeína hoy, estimada", bestDay: "Día de la semana en que más se bebe"),
        "it": Labels(
            today: "Bevuto oggi", goal: "Obiettivo giornaliero", remaining: "Resta da bere oggi", yesterday: "Bevuto ieri",
            week: "Totale degli ultimi 7 giorni", average: "Media al giorno", streak: "Serie in corso", days: "giorni",
            caffeine: "Caffeina oggi, stimata", bestDay: "Giorno della settimana in cui si beve di più"),
        "ja": Labels(
            today: "今日飲んだ量", goal: "毎日の目標", remaining: "今日の残り", yesterday: "昨日飲んだ量", week: "過去7日間の合計", average: "平均の量",
            streak: "連続記録", days: "日", caffeine: "今日のカフェイン（推定）", bestDay: "最もよく飲む曜日"),
        "nl": Labels(
            today: "Vandaag gedronken", goal: "Dagdoel", remaining: "Vandaag nog te drinken", yesterday: "Gisteren gedronken",
            week: "Totaal van de laatste 7 dagen", average: "Gemiddelde per dag", streak: "Huidige reeks", days: "dagen",
            caffeine: "Cafeïne vandaag, geschat", bestDay: "Weekdag met de meeste drankjes"),
        "pt": Labels(
            today: "Bebido hoje", goal: "Meta diária", remaining: "Falta beber hoje", yesterday: "Bebido ontem",
            week: "Total dos últimos 7 dias", average: "Média por dia", streak: "Sequência atual", days: "dias",
            caffeine: "Cafeína hoje, estimada", bestDay: "Dia da semana em que mais se bebe"),
        "zh-Hans": Labels(
            today: "今天已喝", goal: "每日目标", remaining: "今天还差", yesterday: "昨天喝了", week: "最近7天总量", average: "日均", streak: "当前连续",
            days: "天", caffeine: "今天的咖啡因（估算）", bestDay: "喝得最多的星期"),
    ]
}
