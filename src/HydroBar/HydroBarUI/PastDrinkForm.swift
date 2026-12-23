//
//  PastDrinkForm.swift
//  HydroBar
//
//  Ajout d'une prise oubliée, ou d'une boisson typée bue à l'instant (l'heure
//  vaut maintenant par défaut). Formulaire en ligne dans le journal du jour :
//  une feuille modale s'accorde mal d'un popover de barre de menu.
//

import SwiftUI

/// Une prise comprise par « Demander », à vérifier avant « Ajouter ».
struct IntakeCheck {
    let drinkID: String
    /// Absente : à saisir, le champ prend le focus.
    let ml: Double?
    let date: Date
    /// « Ajouter » : la quantité, la boisson et l'heure telles que corrigées.
    let onConfirm: (_ ml: Double, _ drinkID: String, _ date: Date) -> Void
}

struct PastDrinkForm: View {
    @ObservedObject var manager: HydrationManager
    /// Jour du détail d'un jour (spec § 3.4) : seule l'heure se choisit, dans
    /// ce jour et pas après maintenant. `nil` : journal du jour, un an en arrière.
    let day: Date?
    /// La quantité ajoutée (ml), avant `onDone` : l'iPhone joue le versement.
    let onAdded: (Double) -> Void
    let onDone: () -> Void
    /// « Demander » : la prise comprise, à vérifier. Le formulaire la rend sans
    /// rien ajouter lui-même.
    let check: IntakeCheck?

    @State private var date: Date
    /// Lu au moment d'ajouter, pas à la validation du champ : sur macOS, un
    /// clic sur un bouton ne retire pas le focus du champ, et la valeur tapée
    /// serait ignorée.
    @State private var amountText = ""
    @State private var isInvalid = false
    /// Eau par défaut (spec § 3.5).
    @State private var drinkID: String

    init(manager: HydrationManager, day: Date? = nil, check: IntakeCheck? = nil, onAdded: @escaping (Double) -> Void = { _ in },
         onDone: @escaping () -> Void = {}) {
        self.manager = manager
        self.day = day
        self.check = check
        _drinkID = State(initialValue: check?.drinkID ?? DrinkCatalog.waterID)
        self.onAdded = onAdded
        self.onDone = onDone
        // Maintenant par défaut (sur l'iPhone, c'est aussi le chemin d'une
        // boisson typée bue à l'instant) ; midi pour un jour passé.
        // (`displayedNow` : l'heure réelle, sauf l'heure figée des captures en Debug.)
        let now = manager.displayedNow
        _date = State(initialValue: check?.date ?? day.map { DayDetail.defaultEntryDate(for: $0, now: now, calendar: .current) } ?? now)
    }

    /// Un an en arrière suffit : au-delà, c'est une restauration (F4). Pour
    /// un jour donné : ce jour, sans dépasser maintenant.
    private var allowedDates: ClosedRange<Date> {
        let now = manager.displayedNow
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
    @FocusState private var isTypingAmount: Bool

    /// À partir de xxLarge, les pastilles de date et d'heure ne tiennent plus
    /// à côté de leur libellé : chaque libellé passe au-dessus de sa commande.
    private var stacksFields: Bool { dynamicTypeSize >= .xxLarge }

    /// iPhone : l'habillage du site, en grille libellés / commandes (spec
    /// Correctifs perso § 1) ; la surface est posée par `PastDrinkSection`.
    /// Les champs, les liaisons et `add()` sont ceux du Mac.
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            DrinkChipRow(manager: manager, selectedID: $drinkID, firstID: check?.drinkID)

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
                    .foregroundStyle(Color.orange)
            }

            // L'un sous l'autre quand ils ne tiennent plus côte à côte.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { formButtons }
                VStack(alignment: .trailing, spacing: 10) { formButtons }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .onAppear {
            guard let check else { amountText = fieldText(manager.quickPresets.first?.ml ?? 250); return }
            amountText = check.ml.map(fieldText) ?? ""
            isTypingAmount = check.ml == nil
        }
    }

    @ViewBuilder private var formButtons: some View {
        if check == nil {
            Button { onDone() } label: {
                pill(String(localized: "Cancel", comment: "Cancel button"), fill: Brand.pillFill)
            }
            .buttonStyle(PressableStyle())
        }
        Button(action: add) {
            pill(String(localized: "Add", comment: "Past drink form: confirm"), fill: Brand.action)
        }
        .buttonStyle(PressableStyle())
        .keyboardShortcut(.defaultAction)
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
                    .fill(Color.white.opacity(0.10)))
                // Le pavé décimal n'a pas de touche Entrée : pas d'onSubmit,
                // le bouton OK du clavier vient de KeyboardDoneToolbar
                // (posé sur la liste du journal).
                .accessibilityLabel(amountTitle)
            Text(verbatim: manager.selectedUnit.symbol)
                .font(BrandFonts.text(16, relativeTo: .subheadline))
                .foregroundStyle(Brand.labelOnDark2)
        }
    }

    private func pill(_ title: String, fill: Color) -> some View {
        Text(verbatim: title)
            .font(BrandFonts.text(LogFormFit.fontSize, weight: .bold, relativeTo: .subheadline))
            .foregroundStyle(Color.white)
            .lineLimit(1)
            .minimumScaleFactor(LogFormFit.minimumButtonScale)
            .padding(.horizontal, LogFormFit.buttonPadding)
            .frame(minHeight: 44)
            .background(Capsule().fill(fill))
            .contentShape(Capsule())
    }
    #else
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            DrinkChipRow(manager: manager, selectedID: $drinkID)

            DatePicker(String(localized: "When", comment: "Past drink form: date and time"),
                       selection: $date, in: allowedDates, displayedComponents: dateComponents)
                .datePickerStyle(.compact)
                .font(Theme.Font.callout)

            HStack(spacing: 8) {
                Text("Amount", comment: "Past drink form: amount")
                    .font(Theme.Font.callout)
                TextField("", text: $amountText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                    .onSubmit(add)
                Text(verbatim: manager.selectedUnit.symbol)
                    .font(Theme.Font.callout)
                    .foregroundColor(.secondary)
                Spacer()
            }

            if isInvalid {
                Text(String(format: String(localized: "Between %@ and %@",
                                           comment: "Validation hint for a numeric field; %@ are the bounds"),
                            manager.displayValue(for: HydrationLimits.single.lowerBound),
                            manager.displayValue(for: HydrationLimits.single.upperBound)))
                    .font(Theme.Font.footnote)
                    .foregroundColor(.orange)
            }

            HStack {
                Spacer()
                Button(String(localized: "Cancel", comment: "Cancel button")) { onDone() }
                Button(String(localized: "Add", comment: "Past drink form: confirm"), action: add)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.small)
        }
        .padding(8)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(6)
        .onAppear { amountText = fieldText(manager.quickPresets.first?.ml ?? 250) }
    }
    #endif

    private func fieldText(_ ml: Double) -> String {
        NumberInput.fieldText(manager.selectedUnit.fromMl(ml), fractionDigits: manager.selectedUnit.inputFractionDigits)
    }

    private func add() {
        guard let value = NumberInput.parse(amountText) else {
            isInvalid = true
            return
        }
        // Quantité comprise laissée telle quelle : sans l'arrondi du champ (250 ml ≠ 8,5 oz).
        let ml = check?.ml.flatMap { fieldText($0) == amountText ? $0 : nil } ?? manager.mlValue(from: value)
        guard HydrationLimits.single.contains(ml) else {
            isInvalid = true
            return
        }
        if let check { return check.onConfirm(ml, drinkID, min(date, manager.displayedNow)) }
        manager.addPastDrink(amount: ml, at: min(date, Date()), drink: manager.drink(withID: drinkID))
        onAdded(ml)
        onDone()
    }
}
