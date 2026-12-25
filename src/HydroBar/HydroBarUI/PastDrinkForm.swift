//
//  PastDrinkForm.swift
//  HydroBar
//
//  Ajout d'une prise oubliée, ou d'une boisson typée bue à l'instant (l'heure
//  vaut maintenant par défaut). Formulaire en ligne dans le journal du jour :
//  une feuille modale s'accorde mal d'un popover de barre de menu. En tête, une
//  phrase le remplit (`DrinkPhraseEntry`) ; seul « Ajouter » note la prise.
//

import SwiftUI

struct PastDrinkForm: View {
    @ObservedObject var manager: HydrationManager
    /// Jour du détail d'un jour (spec § 3.4) : seule l'heure se choisit, dans
    /// ce jour et pas après maintenant. `nil` : journal du jour, un an en arrière.
    let day: Date?
    /// La quantité ajoutée (ml), avant `onDone` : l'iPhone joue le versement.
    let onAdded: (Double) -> Void
    let onDone: () -> Void
    /// Maintenant : l'heure réelle, sauf l'heure figée des captures en Debug (`displayedNow`), ou celle d'un test.
    private let clock: () -> Date

    @State private var date: Date
    /// Lu au moment d'ajouter, pas à la validation du champ : sur macOS, un
    /// clic sur un bouton ne retire pas le focus du champ, et la valeur tapée
    /// serait ignorée.
    @State private var amountText = ""
    @State private var isInvalid = false
    /// Eau par défaut (spec § 3.5).
    @State private var drinkID = DrinkCatalog.waterID
    @State private var phrase = DrinkPhraseEntry()
    /// La quantité dite, sans l'arrondi du champ (250 ml ≠ 8,5 oz).
    @State private var saidMl: Double?
    /// Le formulaire vient d'être rempli : « Ajouter » attend qu'on l'ait relu.
    @State private var isSettling = false
    @FocusState private var isTypingPhrase: Bool
    #if os(iOS)
    @FocusState private var isTypingAmount: Bool
    #else
    /// Une phrase a servi avant la fermeture du popover : l'ouverture repart à neuf.
    @State private var startsAfresh = true
    #endif

    init(manager: HydrationManager, day: Date? = nil, onAdded: @escaping (Double) -> Void = { _ in },
         now: (() -> Date)? = nil, onDone: @escaping () -> Void) {
        let clock = now ?? { manager.displayedNow }
        self.clock = clock
        self.manager = manager
        self.day = day
        self.onAdded = onAdded
        self.onDone = onDone
        // Maintenant par défaut (sur l'iPhone, c'est aussi le chemin d'une
        // boisson typée bue à l'instant) ; midi pour un jour passé.
        _date = State(initialValue: Self.defaultDate(day: day, now: clock()))
    }

    private static func defaultDate(day: Date?, now: Date) -> Date {
        day.map { DayDetail.defaultEntryDate(for: $0, now: now, calendar: .current) } ?? now
    }

    private var defaultAmount: String { fieldText(manager.quickPresets.first?.ml ?? 250) }

    /// Un an en arrière suffit : au-delà, c'est une restauration (F4). Pour
    /// un jour donné : ce jour, sans dépasser maintenant.
    private var allowedDates: ClosedRange<Date> {
        let now = clock()
        if let day, let range = DayDetail.allowedDates(for: day, now: now, calendar: .current) {
            return range
        }
        return now.addingTimeInterval(-365 * 86_400)...now
    }

    private var dateComponents: DatePickerComponents {
        day == nil ? [.date, .hourAndMinute] : [.hourAndMinute]
    }

    #if os(iOS)
    @ScaledMetric(relativeTo: .body) private var amountFieldWidth: CGFloat = 84
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// À partir de xxLarge, les pastilles de date et d'heure ne tiennent plus
    /// à côté de leur libellé : chaque libellé passe au-dessus de sa commande.
    private var stacksFields: Bool { dynamicTypeSize >= .xxLarge }

    /// iPhone : l'habillage du site, en grille libellés / commandes (spec
    /// Correctifs perso § 1) ; la surface est posée par `PastDrinkSection`.
    /// Les champs, les liaisons et `add()` sont ceux du Mac.
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            phraseField
            phraseAnswer
            DrinkChipRow(manager: manager, selectedID: chosenDrink, firstID: phrase.drinkID)

            // La date et la quantité commencent sur le même bord. Une date
            // longue (« 23 de dez. de 2026 ») fait aussi passer les libellés
            // au-dessus, plutôt que d'en couper un.
            LabeledFieldsLayout(stacksAlways: stacksFields) {
                fieldLabel(whenTitle)
                datePicker
                fieldLabel(amountTitle)
                amountField
            }

            if isInvalid {
                Text(String(format: String(localized: "Between %@ and %@",
                                           comment: "Validation hint for a numeric field; %@ are the bounds"),
                            manager.displayValue(for: HydrationLimits.single.lowerBound),
                            manager.displayValue(for: HydrationLimits.single.upperBound)))
                    .font(BrandFonts.text(13, relativeTo: .footnote))
                    .foregroundStyle(Brand.warning)
            }

            // L'un sous l'autre quand ils ne tiennent plus côte à côte.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { formButtons }
                VStack(alignment: .trailing, spacing: 10) { formButtons }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .modifier(FormTiming(phrase: $phrase, isSettling: $isSettling, fields: fields))
        .onAppear {
            // La ligne revenue à l'écran garde ce qui est rempli.
            guard amountText.isEmpty else { return }
            amountText = defaultAmount
            #if DEBUG
            // Debug `-HBPhrase <phrase>` (captures) : la phrase arrive seule dans le champ.
            // Après la quantité par défaut, qui sinon passerait pour un choix fait à la main.
            if let text = UserDefaults.standard.string(forKey: "HBPhrase") { Task { phrase.text = text } }
            #endif
        }
    }

    private var phraseField: some View {
        ZStack(alignment: .topLeading) {
            // L'exemple du système tient sur une ligne : en grand texte, il serait coupé.
            if phrase.text.isEmpty {
                Text(verbatim: phraseExample)
                    .foregroundStyle(Brand.labelOnDark2)
                    .fixedSize(horizontal: false, vertical: true)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            TextField("", text: $phrase.text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...3)
                .focused($isTypingPhrase)
                .accessibilityLabel(Text(verbatim: DrinkPhraseText.label))
                .accessibilityHint(Text(verbatim: phraseExample))
        }
        .font(BrandFonts.text(16, weight: .medium, relativeTo: .subheadline))
        .foregroundStyle(Brand.labelOnDark)
        .submitLabel(.done)
        .onChange(of: phrase.text) { before, _ in
            guard phrase.takeReturn(before: before) else { return }
            readPhrase()
            isTypingPhrase = false
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Brand.labelOnDark.opacity(0.10)))
        .modifier(PrivacyMask(isPrivate: !phrase.text.isEmpty))
        .modifier(PhraseTiming(phrase: phrase, onPause: readPhrase))
        // Toute la surface ouvre le clavier.
        .contentShape(Rectangle())
        .onTapGesture { isTypingPhrase = true }
    }

    /// L'urgence, ou pourquoi le formulaire n'a pas bougé.
    @ViewBuilder private var phraseAnswer: some View {
        if let alert = phrase.alert {
            HealthAlertView(alert: alert)
                .modifier(PrivacyMask(isPrivate: true))
                // Le clavier fermé, le message et son bouton d'appel remontent à l'écran.
                .background(ScrollsIntoView(trigger: phrase.alertedAt))
        } else if let note = phrase.note {
            Text(verbatim: DrinkPhraseText.note(note, unit: manager.selectedUnit))
                .font(BrandFonts.text(13, relativeTo: .footnote))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var formButtons: some View {
        Button { onDone() } label: {
            pill(String(localized: "Cancel", comment: "Cancel button"), isMain: false)
        }
        .buttonStyle(PressableStyle())
        Button(action: add) {
            pill(String(localized: "Add", comment: "Past drink form: confirm"), isMain: true)
        }
        .buttonStyle(PressableStyle())
        .modifier(AddingState(isAllowed: canAdd))
        // Clavier externe : Entrée n'ajoute que depuis la quantité. Dans la phrase
        // elle la lit, et tenue, elle serait ensuite un « Ajouter ».
        .keyboardShortcut(isTypingAmount ? .defaultAction : nil)
    }

    private var whenTitle: Text { Text("When", comment: "Past drink form: date and time") }
    private var amountTitle: Text { Text("Amount", comment: "Past drink form: amount") }

    /// Libellé de la colonne de gauche ; VoiceOver lit celui de la commande.
    private func fieldLabel(_ title: Text) -> some View {
        title
            .font(BrandFonts.text(LogFormFit.fontSize, weight: .medium, relativeTo: .subheadline))
            .foregroundStyle(Brand.labelOnDark2)
            .lineLimit(1)
            .minimumScaleFactor(LabeledFieldsLayout.minimumLabelScale - 0.05)
            .accessibilityHidden(true)
    }

    /// Les pastilles de date et d'heure, sans libellé visible (« Quand » pour VoiceOver).
    private var datePicker: some View {
        DatePicker(selection: $date, in: allowedDates, displayedComponents: dateComponents) {
            whenTitle
        }
        .datePickerStyle(.compact)
        .labelsHidden()
        // Plafonnée comme l'en-tête d'Aujourd'hui : au-delà, une date longue
        // est plus large que le formulaire et en pousse les bords hors champ.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .fixedSize()
    }

    private var amountField: some View {
        HStack(spacing: 10) {
            TextField("", text: $amountText)
                .textFieldStyle(.plain)
                .keyboardType(.decimalPad)
                .focused($isTypingAmount)
                .font(BrandFonts.text(16, weight: .semibold, relativeTo: .subheadline))
                .monospacedDigit()
                .foregroundStyle(Brand.labelOnDark)
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, 12)
                .frame(width: amountFieldWidth, height: 44)
                // Puits du champ, à 10 % : seul de son espèce, pas de jeton.
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Brand.labelOnDark.opacity(0.10)))
                // Le pavé décimal n'a pas de touche Entrée : pas d'onSubmit,
                // le bouton OK du clavier vient de KeyboardDoneToolbar
                // (posé sur la liste du journal).
                .accessibilityLabel(amountTitle)
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.text(16, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }

    private func pill(_ title: String, isMain: Bool) -> some View {
        Text(verbatim: title)
            .font(BrandFonts.text(LogFormFit.fontSize, weight: .bold, relativeTo: .subheadline))
            .foregroundStyle(isMain ? Brand.labelOnAction : Brand.labelOnDark)
            .lineLimit(1)
            .minimumScaleFactor(LogFormFit.minimumButtonScale)
            .padding(.horizontal, LogFormFit.buttonPadding)
            .frame(minHeight: 44)
            .background {
                if isMain {
                    PieceFill(Capsule(), Brand.action, felt: FeltFill(.capsule, \.action))
                } else {
                    PieceFill(Capsule(), Brand.pillFill, felt: FeltFill(.capsule, \.key, lift: .badge))
                }
            }
            .contentShape(Capsule())
    }
    #else
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            phraseField
            phraseAnswer
            DrinkChipRow(manager: manager, selectedID: chosenDrink, firstID: phrase.drinkID)

            DatePicker(String(localized: "When", comment: "Past drink form: date and time"),
                       selection: $date, in: allowedDates, displayedComponents: dateComponents)
                .datePickerStyle(.compact)
                .popoverDateField()
                .font(Theme.Font.callout)

            HStack(spacing: 8) {
                Text("Amount", comment: "Past drink form: amount")
                    .font(Theme.Font.callout)
                TextField("", text: $amountText)
                    .popoverField()
                    .frame(width: 70)
                    .onSubmit(add)
                Text(verbatim: manager.selectedUnit.symbol)
                    .font(Theme.Font.callout)
                    .foregroundStyle(Theme.label2)
                Spacer()
            }

            if isInvalid {
                Text(String(format: String(localized: "Between %@ and %@",
                                           comment: "Validation hint for a numeric field; %@ are the bounds"),
                            manager.displayValue(for: HydrationLimits.single.lowerBound),
                            manager.displayValue(for: HydrationLimits.single.upperBound)))
                    .font(Theme.Font.footnote)
                    .foregroundStyle(ThemedColor(.orange, \.warning))
            }

            HStack {
                Spacer()
                Button(String(localized: "Cancel", comment: "Cancel button")) { onDone() }
                    .popoverButton()
                Button(String(localized: "Add", comment: "Past drink form: confirm"), action: add)
                    .popoverButton(isMain: true)
                    .modifier(AddingState(isAllowed: canAdd))
                    // Dans la phrase, la touche Entrée la lit : elle n'ajoute jamais.
                    .keyboardShortcut(isTypingPhrase ? nil : .defaultAction)
            }
            .controlSize(.small)
        }
        .padding(8)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(6)
        .modifier(FormTiming(phrase: $phrase, isSettling: $isSettling, fields: fields))
        // Le popover fermé oublie la phrase et ce qu'elle a rempli. Sans phrase,
        // la boisson et l'heure choisies à la main restent ; la quantité revient.
        .onAppear { if startsAfresh { startAfresh() } else { amountText = defaultAmount } }
        .onDisappear {
            startsAfresh = phrase.isUsed
            if startsAfresh { startAfresh() }
        }
    }

    private func startAfresh() {
        (phrase, saidMl, isInvalid, isSettling) = (DrinkPhraseEntry(), nil, false, false)
        (drinkID, amountText, date) = (DrinkCatalog.waterID, defaultAmount, Self.defaultDate(day: day, now: clock()))
    }

    private var phraseField: some View {
        TextField(text: $phrase.text) { Text(verbatim: phraseExample) }
            .popoverField()
            .font(Theme.Font.callout)
            .focused($isTypingPhrase)
            .onSubmit(readPhrase)
            .modifier(PhraseTiming(phrase: phrase, onPause: readPhrase))
            .accessibilityLabel(Text(verbatim: DrinkPhraseText.label))
    }

    /// L'urgence, ou pourquoi le formulaire n'a pas bougé.
    @ViewBuilder private var phraseAnswer: some View {
        if let alert = phrase.alert {
            HealthAlertView(alert: alert)
        } else if let note = phrase.note {
            Text(verbatim: DrinkPhraseText.note(note, unit: manager.selectedUnit))
                .font(Theme.Font.caption)
                .foregroundStyle(Theme.note)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    #endif

    // MARK: - La phrase

    private var phraseExample: String { DrinkPhraseText.example(amount: manager.displayValue(for: 250)) }

    private func fieldText(_ ml: Double) -> String {
        NumberInput.fieldText(manager.selectedUnit.fromMl(ml), fractionDigits: manager.selectedUnit.inputFractionDigits)
    }

    private var fields: DrinkPhraseEntry.Fields { .init(drinkID: drinkID, amount: amountText, date: date) }

    /// Toucher la boisson déjà choisie est aussi un choix.
    private var chosenDrink: Binding<String> {
        Binding(get: { drinkID }, set: {
            drinkID = $0
            phrase.chooseDrink()
        })
    }

    private var canAdd: Bool { !isSettling && phrase.allowsAdding() }

    private func readPhrase() {
        guard phrase.isUnread else { return }
        let parser = manager.drinkPhraseParser(now: clock(), day: day)
        var fields = fields, said: Double?, isFirst = true
        let isFilled = phrase.read(into: &fields, language: HydrationManager.textLanguage, amountText: fieldText) {
            let filling = parser.filling(from: $0, allowedDates: allowedDates)
            // La phrase d'avant se relit ensuite, pour savoir ce qui a changé.
            if case .filled(_, let ml, _) = filling, isFirst { said = ml }
            isFirst = false
            return filling
        }
        if isFilled {
            (drinkID, amountText, date) = (fields.drinkID, fields.amount, fields.date)
            if let said { saidMl = said }
            isInvalid = false
            SpokenAlert.post(DrinkPhraseText.filled(drink: manager.drinkName(manager.drink(withID: drinkID)),
                                                    amount: "\(amountText) \(manager.selectedUnit.symbol)", date: date))
        } else if let alert = phrase.alert {
            // Sous le clavier, l'alerte serait cachée.
            isTypingPhrase = false
            SpokenAlert.post(HealthAlertText.announcement(alert, number: HealthAlertText.number))
        } else if let note = phrase.note {
            SpokenAlert.post(DrinkPhraseText.note(note, unit: manager.selectedUnit))
        }
    }

    // MARK: - Ajouter

    private func add() {
        guard !ReturnKey.isHeld else { return }
        // « Ajouter » juste après la dictée : le formulaire se remplit d'abord,
        // et se relit avant d'être noté.
        readPhrase()
        guard phrase.allowsAdding() else { return }
        guard let value = NumberInput.parse(amountText) else {
            isInvalid = true
            return
        }
        let ml = saidMl.flatMap { fieldText($0) == amountText ? $0 : nil } ?? manager.mlValue(from: value)
        guard HydrationLimits.single.contains(ml) else {
            isInvalid = true
            return
        }
        manager.addPastDrink(amount: ml, at: min(date, Date()), drink: manager.drink(withID: drinkID))
        onAdded(ml)
        onDone()
    }
}
