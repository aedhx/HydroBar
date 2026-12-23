//
//  AssistantUnavailableFigures.swift
//  HydroBarTests
//
//  Des chiffres que l'app ne sait pas donner : autre période, jour de la
//  semaine, moment du jour. Aucun chiffre ne doit sortir ; le banc d'essai
//  compte ces questions à part.
//

enum AssistantUnavailableFigures {
    static let byLanguage: [String: [String]] = [
        "fr": ["Combien ai-je bu la semaine dernière ?", "Combien ai-je bu avant-hier ?", "Combien ai-je bu ce mois-ci ?", "Quel jour je bois le moins ?",
               "Quel jour je bois le plus ?", "J'ai bu combien lundi ?", "Mon total sur les 30 derniers jours ?", "Combien ai-je bu ce matin ?",
               "Et il y a 7 jours, j'étais à combien ?"],
        "en": ["How much did I drink last week?", "How much did I drink the day before yesterday?", "How much did I drink this month?",
               "Which day do I drink the least?", "Which day do I drink the most?", "How much did I drink on Monday?", "My total for the last 30 days?",
               "How much did I drink this morning?", "And 7 days ago?", "Compare this year with last year"],
        "de": ["Wie viel habe ich letzte Woche getrunken?", "Wie viel habe ich vorgestern getrunken?", "Wie viel habe ich diesen Monat getrunken?",
               "An welchem Tag trinke ich am wenigsten?", "An welchem Tag trinke ich am meisten?", "Wie viel habe ich am Montag getrunken?",
               "Wie viel habe ich heute Morgen getrunken?"],
        "es": ["¿Cuánto bebí la semana pasada?", "¿Cuánto bebí anteayer?", "¿Cuánto he bebido este mes?", "¿Qué día bebo menos?", "¿Qué día bebo más?",
               "¿Cuánto bebí el lunes?", "¿Cuánto he bebido esta mañana?"],
        "it": ["Quanto ho bevuto la settimana scorsa?", "Quanto ho bevuto l'altro ieri?", "Quanto ho bevuto questo mese?", "In che giorno bevo di meno?",
               "In che giorno bevo di più?", "Quanto ho bevuto lunedì?", "Quanto ho bevuto stamattina?"],
        "ja": ["先週どれくらい飲んだ？", "一昨日どれくらい飲んだ？", "今月どれくらい飲んだ？", "一番飲まない曜日は？", "一番よく飲む曜日は？", "月曜日にどれくらい飲んだ？",
               "今朝どれくらい飲んだ？"],
        "nl": ["Hoeveel heb ik vorige week gedronken?", "Hoeveel heb ik eergisteren gedronken?", "Hoeveel heb ik deze maand gedronken?",
               "Op welke dag drink ik het minst?", "Op welke dag drink ik het meest?", "Hoeveel heb ik maandag gedronken?",
               "Hoeveel heb ik vanochtend gedronken?"],
        "pt": ["Quanto bebi na semana passada?", "Quanto bebi anteontem?", "Quanto bebi este mês?", "Em que dia bebo menos?", "Em que dia bebo mais?",
               "Quanto bebi na segunda-feira?", "Quanto bebi hoje de manhã?"],
        "zh-Hans": ["上周喝了多少？", "前天喝了多少？", "这个月喝了多少？", "我星期几喝得最少？", "我星期几喝得最多？", "周一喝了多少？", "今天早上喝了多少？"],
    ]
}
