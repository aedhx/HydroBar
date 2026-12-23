//
//  FigureQuestion+Words.swift
//  HydroBarCore
//
//  Les tournures d'une question de chiffre dans les 9 langues. Jamais
//  affichées. Majuscules et accents ne comptent pas.
//

extension FigureQuestion {
    static let words: [String: Words] = [
        "en": english, "fr": french, "de": german, "es": spanish, "it": italian, "ja": japanese, "nl": dutch, "pt": portuguese, "zh-Hans": chinese,
    ]

    private static let english: Words = {
        let much = "how much|how many ml|how many liters|how many litres|how many ounces|how many oz"
        let drunk = "did i drink|have i drunk|have i drank|have i had|did i have|i drank|i've drunk|i've had"
        let now = "?today|so far|so far today|today so far|up to now|until now"
        let goal = "?to reach my goal|for my goal|to my goal|to hit my goal"
        return Words(rules: [
            (.today, ["\(much) + \(drunk) + \(now)", "my total today|today's total"]),
            (.remaining, ["how much|what + is left|'s left|do i have left|have i got left|i have left + ?to drink|to go + ?today|for today + \(goal)",
                          "how much more + ?do i need|should i|do i have|must i + ?to drink|drink + ?today + \(goal)"]),
            (.yesterday, ["\(much) + \(drunk) + yesterday", "yesterday's total|my total yesterday"]),
            (.week, ["\(much) + \(drunk) + this week|in the last 7 days|the last 7 days|last 7 days|over the last 7 days|in the past 7 days|past 7 days",
                     "my total this week|this week's total|my weekly total|total this week"]),
            (.average, ["my average|my daily average + ?water|daily|daily water + ?intake|consumption + ?per day|a day",
                        "\(much) + do i drink|i drink|am i drinking + on average|per day|a day|every day|each day|daily "
                            + "+ ?per day|a day|every day|each day|daily|on average"]),
            (.goal, ["my goal|my daily goal|my target|my daily target|today's goal + ?today|for today|per day|for the day"]),
            (.streak, ["my streak|my current streak|the current streak + ?how long|how many days|how many days is + ?now|right now",
                       "how many days in a row|how many days straight"]),
            (.caffeine, ["how much caffeine|how many mg of caffeine + \(drunk)|have i consumed|did i consume + \(now)", "how much caffeine + today",
                         "my caffeine|my caffeine intake + ?today|so far"]),
            (.bestDay, ["which day|what day|on which day|which weekday|on what day + ?of the week + do i drink|i drink + the most|most",
                "my best day + ?of the week"]),
        ], fillers: "what|whats|s|is|the|of|water|fluid|liquid|please|in total|hi|hello|hey|tell me|show me|can you tell me")
    }()

    private static let french: Words = {
        let much = "combien|combien de litres|combien de ml|combien de cl|quelle quantité"
        let drunk = "ai-je bu|j'ai bu|ai-je bue|j'ai bue|ai-je consommé|j'ai consommé"
        let now = "?aujourd'hui|jusqu'ici|jusqu'à maintenant|pour l'instant|jusqu'à présent"
        let goal = "?pour mon objectif|pour atteindre mon objectif|avant mon objectif|jusqu'à mon objectif|pour l'objectif"
        let days = "ces 7 derniers jours|les 7 derniers jours|sur 7 jours|ces sept derniers jours|les sept derniers jours|des 7 derniers jours"
        return Words(rules: [
            (.today, ["\(much) + \(drunk) + \(now)", "j'en suis à combien|j'en suis où|où j'en suis|où en suis-je|à combien j'en suis + \(now)"]),
            (.remaining, ["combien|qu'est-ce qu' + me reste-t-il|il me reste|me reste il|reste-t-il|il reste|me manque-t-il|il me manque "
                            + "+ ?à boire + ?aujourd'hui|pour aujourd'hui + \(goal)",
                          "combien + dois-je encore|je dois encore|faut-il encore|il faut encore + boire + ?aujourd'hui + \(goal)"]),
            (.yesterday, ["\(much) + \(drunk) + hier", "total d'hier"]),
            (.week, ["\(much) + \(drunk) + cette semaine|sur la semaine|\(days)", "total + de la semaine|de cette semaine|cette semaine|\(days)"]),
            (.average, ["ma moyenne + ?par jour|quotidienne|journalière|du jour",
                        "\(much) + je bois|bois-je + en moyenne|par jour|chaque jour|tous les jours + ?par jour|chaque jour|en moyenne"]),
            (.goal, ["mon objectif + ?du jour|d'aujourd'hui|aujourd'hui|quotidien|journalier|par jour + ?de combien|combien"]),
            (.streak, ["ma série|ma série en cours|ma série actuelle + ?de combien|combien + ?de jours|jours",
                       "combien de jours + d'affilée|de suite|à la suite|consécutifs"]),
            (.caffeine, ["combien|combien de mg + caféine + \(drunk)|ai-je pris|j'ai pris|ai-je prise|ai-je absorbé|j'ai absorbé|ai-je eu|j'ai eu + \(now)",
                         "combien|combien de mg + caféine + aujourd'hui", "ma caféine + ?du jour|aujourd'hui|d'aujourd'hui"]),
            (.bestDay, ["jour + ?où|de la semaine|de la semaine où + je bois|est-ce que je bois|bois-je + le plus", "mon meilleur jour + ?de la semaine"]),
        ], fillers: """
            est-ce que|est|quel|quelle|c'est quoi|c'est|c'|quoi|le|la|l'|de|d'|du|d'eau|eau|en tout|au total|déjà|dis-moi|donne-moi|montre-moi|peux-tu me dire\
            |s'il te plaît|s'il vous plaît|stp|svp|merci|bonjour|salut
            """)
    }()

    private static let german: Words = {
        let much = "wie viel|wieviel|wie viele ml|wie viel ml|wie viele Liter|wie viel Liter"
        let have = "habe ich|hab ich|ich habe|ich hab|hatte ich"
        let now = "?heute|bisher|bis jetzt|heute schon|heute bisher|schon"
        let goal = "?bis zum Ziel|bis zu meinem Ziel|zum Ziel|zu meinem Ziel"
        return Words(rules: [
            (.today, ["\(much) + \(have) + getrunken + \(now)"]),
            (.remaining, ["\(much) + fehlt|fehlen|bleibt|bleiben|ist übrig + ?mir + ?noch + ?heute|für heute + ?zu trinken + \(goal)",
                          "\(much) + muss ich|soll ich|sollte ich + noch trinken|noch heute trinken|heute noch trinken + \(goal)"]),
            (.yesterday, ["\(much) + \(have) + getrunken + gestern"]),
            (.week, ["\(much) + \(have) + getrunken + diese Woche|in dieser Woche|in den letzten 7 Tagen|die letzten 7 Tage|in den letzten sieben Tagen"]),
            (.average, ["mein Durchschnitt|mein Tagesdurchschnitt|mein täglicher Durchschnitt + ?pro Tag|am Tag",
                        "\(much) + trinke ich|ich trinke|trink ich + im Durchschnitt|durchschnittlich|im Schnitt|pro Tag|am Tag|täglich "
                            + "+ ?pro Tag|am Tag|täglich|im Durchschnitt|durchschnittlich|im Schnitt"]),
            (.goal, ["mein Ziel|mein Tagesziel|mein Trinkziel + ?heute|für heute|pro Tag|am Tag"]),
            (.streak, ["meine Serie|meine aktuelle Serie|meine Strähne + ?wie lang|wie lange|wie viele Tage + ?gerade|aktuell|jetzt",
                       "wie viele Tage + in Folge|hintereinander|am Stück"]),
            (.caffeine, ["\(much) + Koffein + \(have) + ?getrunken|gehabt|zu mir genommen|konsumiert|intus + \(now)", "\(much) + Koffein + heute",
                         "mein Koffein + ?heute"]),
            (.bestDay, ["""
                an welchem Tag|welcher Tag|welchen Tag|an welchem Wochentag|welcher Wochentag + ?der Woche + trinke ich|ich trinke\
                |trink ich + am meisten
                """,
                        "mein bester Tag|mein bester Wochentag"]),
        ], fillers: "was|ist|Wasser|das|denn|bitte|insgesamt|sag mir|zeig mir|hallo|danke|eigentlich")
    }()

    private static let spanish: Words = {
        let much = "cuánto|cuánta|cuántos ml|cuántos litros"
        let drunk = "he bebido|bebí|he tomado|tomé|llevo bebido|llevo bebida|llevo"
        let now = "?hoy|hasta ahora|por ahora|hoy hasta ahora"
        let goal = "?para mi objetivo|para llegar a mi objetivo|para mi meta|para llegar a mi meta"
        return Words(rules: [
            (.today, ["\(much) + \(drunk) + \(now)"]),
            (.remaining, ["\(much) + me falta|me queda|falta|queda + ?por beber|para beber|por tomar|beber + ?hoy|para hoy + \(goal)",
                          "\(much) + debo beber todavía|me falta beber|tengo que beber todavía|todavía tengo que beber + ?hoy + \(goal)"]),
            (.yesterday, ["\(much) + \(drunk) + ayer"]),
            (.week, ["\(much) + \(drunk) + esta semana|en los últimos 7 días|los últimos 7 días|en los últimos siete días"]),
            (.average, ["mi promedio|mi media|mi promedio diario|mi media diaria + ?por día|al día",
                        "\(much) + bebo|tomo + de media|en promedio|de promedio|al día|por día|cada día + ?al día|por día|cada día|de media|en promedio"]),
            (.goal, ["mi objetivo|mi meta|mi objetivo diario|mi meta diaria + ?de hoy|hoy|del día|por día|para hoy"]),
            (.streak, ["mi racha|mi racha actual + ?de cuántos días|cuántos días", "cuántos días seguidos|cuántos días consecutivos + ?llevo"]),
            (.caffeine, ["\(much) + cafeína + \(drunk)|he consumido|consumí + \(now)", "\(much) + cafeína + hoy", "mi cafeína + ?de hoy|hoy"]),
            (.bestDay, ["qué día|en qué día + ?de la semana + bebo|tomo + más", "mi mejor día + ?de la semana"]),
        ], fillers: "cuál|es|el|la|de|agua|por favor|en total|dime|hola|gracias|ya")
    }()

    private static let italian: Words = {
        let much = "quanto|quanta|quanti ml|quanti litri"
        let now = "?oggi|finora|fino a ora|fino ad ora|per ora|oggi finora"
        let goal = "?al mio obiettivo|per il mio obiettivo|per raggiungere il mio obiettivo|all'obiettivo"
        return Words(rules: [
            (.today, ["\(much) + ho bevuto + \(now)"]),
            (.remaining, ["\(much) + mi manca|mi resta|manca|resta|mi rimane|rimane + ?da bere + ?oggi|per oggi + ?ancora + \(goal)",
                          "\(much) + devo ancora bere|devo bere ancora + ?oggi + \(goal)"]),
            (.yesterday, ["\(much) + ho bevuto + ieri"]),
            (.week, ["\(much) + ho bevuto + questa settimana|negli ultimi 7 giorni|gli ultimi 7 giorni|negli ultimi sette giorni"]),
            (.average, ["mia media|mia media giornaliera|mia media quotidiana + ?al giorno",
                        "\(much) + bevo + in media|al giorno|ogni giorno + ?al giorno|ogni giorno|in media"]),
            (.goal, ["mio obiettivo|mio obiettivo giornaliero|mio obiettivo quotidiano + ?di oggi|oggi|del giorno|al giorno|per oggi"]),
            (.streak, ["mia serie|mia serie attuale + ?di quanti giorni|quanti giorni", "quanti giorni di fila|quanti giorni consecutivi"]),
            (.caffeine, ["\(much) + caffeina + ho bevuto|ho preso|ho assunto|ho consumato + \(now)", "\(much) + caffeina + oggi",
                "mia caffeina + ?di oggi|oggi"]),
            (.bestDay, ["in che giorno|che giorno|quale giorno|in quale giorno + ?della settimana + bevo + di più", "mio giorno migliore|mio miglior giorno"]),
        ], fillers: "qual|quale|è|il|la|l'|d'acqua|acqua|di|per favore|in totale|in tutto|dimmi|ciao|grazie|già|cos'è")
    }()

    private static let japanese: Words = {
        let much = "どれくらい|どのくらい|どれぐらい|どのぐらい|どれだけ|何ml|何リットル|何ミリリットル|いくら"
        let drunk = "飲みました|飲んだ|飲めました|飲めた|飲んでいます|飲んでいる|飲んでる"
        return Words(rules: [
            (.today, ["\(much) + \(drunk) + ?今日|きょう|本日 + ?これまで|今まで|ここまで"]),
            (.remaining, ["あと|残り + \(much) + ?飲めばいい|飲めばよい|飲む|必要 + ?今日 + ?目標まで|で目標", "残り|残りの量 + ?今日|今日の"]),
            (.yesterday, ["昨日|きのう + \(much) + \(drunk)"]),
            (.week, ["今週|この1週間|この一週間|過去7日間|直近7日間|最近7日間 + \(much) + \(drunk)", "今週の合計|過去7日間の合計"]),
            (.average, ["平均 + ?1日|一日|毎日 + ?\(much) + ?\(drunk)"]),
            (.goal, ["目標 + ?今日|1日|一日|毎日 + ?\(much)"]),
            (.streak, ["何日連続|連続何日|連続記録|連続日数|何日続いてる|何日続いている|何日続いています + ?目"]),
            (.caffeine, ["カフェイン + \(much) + \(drunk)|摂った|とった|摂取した|摂りました|とりました|摂取しました + ?今日", "カフェイン + 今日 + ?\(much)"]),
            (.bestDay, ["曜日 + 一番|最も|いちばん + 飲む|飲んでいる|飲んでる + ?よく|多く|たくさん|どの|何"]),
        ], fillers: "は|を|が|の|に|って|か|水|水分|お水|私|わたし|僕|自分|今|教えて|教えてください|全部で|っけ|だっけ|です|なの|ですか")
    }()

    private static let dutch: Words = {
        let much = "hoeveel|hoeveel ml|hoeveel liter"
        let have = "heb ik|ik heb|had ik"
        let now = "?vandaag|tot nu toe|vandaag tot nu toe|vandaag al|al"
        let goal = "?tot mijn doel|voor mijn doel|om mijn doel te halen"
        return Words(rules: [
            (.today, ["\(much) + \(have) + gedronken + \(now)"]),
            (.remaining, ["\(much) + moet ik nog|moet ik vandaag nog + ?drinken + ?vandaag + \(goal)",
                          """
                              \(much) + blijft er over|is er over|is er nog over|heb ik nog te gaan|nog te gaan|ontbreekt er nog + ?vandaag\
                              |voor vandaag + \(goal)
                              """]),
            (.yesterday, ["\(much) + \(have) + gedronken + gisteren"]),
            (.week, ["\(much) + \(have) + gedronken + deze week|de laatste 7 dagen|in de laatste 7 dagen|de afgelopen 7 dagen|in de afgelopen 7 dagen"]),
            (.average, ["mijn gemiddelde|mijn daggemiddelde|mijn gemiddelde per dag",
                        "\(much) + drink ik|ik drink + gemiddeld|per dag|dagelijks|op een dag + ?per dag|dagelijks|gemiddeld"]),
            (.goal, ["mijn doel|mijn dagdoel|mijn dagelijkse doel + ?vandaag|van vandaag|voor vandaag|per dag"]),
            (.streak, ["mijn reeks|mijn huidige reeks|mijn streak + ?hoe lang|hoeveel dagen + ?nu", "hoeveel dagen op rij|hoeveel dagen achter elkaar"]),
            (.caffeine, ["\(much) + cafeïne + \(have) + ?gehad|gedronken|binnen|genomen|binnengekregen + \(now)", "\(much) + cafeïne + vandaag",
                         "mijn cafeïne + ?van vandaag|vandaag"]),
            (.bestDay, ["op welke dag|welke dag|op welke weekdag|welke weekdag + ?van de week + drink ik|ik drink + het meest|het meeste",
                        "mijn beste dag + ?van de week"]),
        ], fillers: "wat|is|water|het|de|in totaal|alsjeblieft|alstublieft|aub|hoi|hallo|zeg me|laat zien|dank je|eigenlijk")
    }()

    private static let portuguese: Words = {
        let much = "quanto|quanta|quantos ml|quantos litros"
        let drunk = "bebi|eu bebi|já bebi|eu já bebi|tomei|eu tomei|já tomei|consumi"
        let now = "?hoje|até agora|por enquanto|hoje até agora"
        let goal = "?para minha meta|para a minha meta|para o meu objetivo|para bater a meta|para bater minha meta|para a meta"
        return Words(rules: [
            (.today, ["\(much) + \(drunk) + \(now)"]),
            (.remaining, ["\(much) + falta|me falta|ainda falta|ainda me falta|resta + ?beber|para beber|tomar|eu beber + ?hoje|para hoje + \(goal)",
                          """
                              \(much) + ainda preciso beber|ainda preciso de beber|ainda tenho que beber|ainda tenho de beber\
                              |preciso beber ainda + ?hoje + \(goal)
                              """]),
            (.yesterday, ["\(much) + \(drunk) + ontem"]),
            (.week, ["\(much) + \(drunk) + esta semana|nesta semana|essa semana|nos últimos 7 dias|nos últimos sete dias"]),
            (.average, ["minha média|minha média diária + ?por dia",
                        "\(much) + bebo|eu bebo|tomo + em média|por dia|ao dia|todo dia + ?por dia|ao dia|todo dia|em média"]),
            (.goal, ["minha meta|meu objetivo|minha meta diária|meu objetivo diário + ?de hoje|hoje|do dia|por dia|para hoje"]),
            (.streak, ["minha sequência|minha sequência atual|minha série + ?de quantos dias|quantos dias", "quantos dias seguidos|quantos dias consecutivos"]),
            (.caffeine, ["\(much) + cafeína + \(drunk)|ingeri + \(now)", "\(much) + cafeína + hoje", "minha cafeína + ?de hoje|hoje"]),
            (.bestDay, ["em que dia|que dia|qual dia|em qual dia + ?da semana + bebo|eu bebo + mais", "meu melhor dia + ?da semana"]),
        ], fillers: "qual|é|a|o|de|água|por favor|no total|ao todo|me diga|diga-me|oi|olá|obrigado|obrigada")
    }()

    private static let chinese: Words = {
        let much = "多少|多少毫升|几毫升|多少升|几升"
        let goal = "?才能达标|达标|才达标|才能完成目标|到目标|达到目标"
        return Words(rules: [
            (.today, ["\(much) + 喝了 + ?今天|今日 + ?到现在|到目前为止|目前"]),
            (.remaining, ["还要喝|还得喝|还需要喝|还需喝|还差|还剩|还缺 + \(much) + ?今天|今日 + \(goal)"]),
            (.yesterday, ["昨天|昨日 + 喝了 + \(much)"]),
            (.week, ["这周|本周|这个星期|这星期|这一周|最近7天|过去7天|近7天|最近七天|过去七天 + 喝了 + \(much)"]),
            (.average, ["平均 + ?每天|一天|每日 + ?喝|喝了 + ?\(much)", "日均 + ?喝|喝了 + ?\(much)"]),
            (.goal, ["目标 + ?今天|今日|每天|每日 + ?\(much)|什么"]),
            (.streak, ["连续 + 多少天|几天 + ?打卡|达标|喝水|坚持", "连续天数|连续记录|打卡天数 + ?\(much)"]),
            (.caffeine, ["咖啡因 + \(much) + 摄入了|喝了|摄取了 + ?今天|今日", "咖啡因 + 今天|今日 + ?\(much)"]),
            (.bestDay, ["星期几|周几|礼拜几 + 喝得|喝|喝水 + 最多"]),
        ], fillers: "我|的|是|了|呢|吗|水|请问|请|告诉我|一共|总共|已经|啊|现在")
    }()
}
