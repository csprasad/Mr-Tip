import SwiftUI

struct PremiumSplitView: View {
    @ObservedObject var store: TipStore
    @State private var people: [String] = []
    @State private var newPerson = ""
    @State private var itemTitle = ""
    @State private var itemPrice = ""
    @State private var itemQuantity = 1
    @State private var items: [PremiumItem] = []
    @State private var tip = 18
    @State private var tipMode = "percentage"
    @State private var fixedTip = ""
    @State private var tax = ""
    @State private var discount = ""
    @State private var showSaved = false
    @FocusState private var isInputFocused: Bool

    private var splitResult: SplitCalculationResult {
        SplitMath.calculate(
            items: items,
            people: people,
            discount: Decimal.fromUserInput(discount) ?? 0,
            taxPercent: Decimal.fromUserInput(tax) ?? 0,
            tipPercent: tip,
            fixedTip: Decimal.fromUserInput(fixedTip) ?? 0,
            usesFixedTip: tipMode == "fixed"
        )
    }
    private var subtotal: Decimal { splitResult.subtotal }
    private var discountAmount: Decimal { splitResult.discount }
    private var taxableBase: Decimal { splitResult.taxableBase }
    private var taxAmount: Decimal { splitResult.tax }
    private var tipAmount: Decimal { splitResult.tip }
    private var grandTotal: Decimal { splitResult.total }

    private var currencySymbol: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = store.currency
        return formatter.currencySymbol ?? store.currency
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                    .onTapGesture { isInputFocused = false }
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text("Good food.\nFair shares.")
                            .font(.system(size: 34, weight: .semibold, design: .serif))
                            .tracking(-1.2).foregroundStyle(Palette.ink)
                        peopleSection
                        addItemSection
                        itemsSection
                        breakdown
                    }
                    .padding(22)
                    .frame(maxWidth: 760)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isInputFocused = false }
                }
            }
            .onAppear {
                if people.isEmpty {
                    people = store.defaultSplitPeople
                    tip = store.defaultTip
                }
            }
            .onChange(of: store.userName) { oldName, _ in
                let previousName = oldName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "You"
                    : oldName.trimmingCharacters(in: .whitespacesAndNewlines)
                if let index = people.firstIndex(of: previousName) {
                    if people.contains(store.displayName), store.displayName != previousName {
                        people.remove(at: index)
                    } else {
                        people[index] = store.displayName
                    }
                }
            }
        }
    }

    private var peopleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "At the table · \(people.count)")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(people, id: \.self) { name in
                        HStack(spacing: 7) {
                            Circle().fill(Palette.lime).frame(width: 8, height: 8)
                            Text(name).font(.system(size: 12, weight: .semibold, design: .rounded))
                            Button {
                                guard people.count > 1 else { return }
                                people.removeAll { $0 == name }
                                for index in items.indices {
                                    items[index].people.remove(name)
                                    if items[index].people.isEmpty {
                                        items[index].people = Set(people)
                                    }
                                }
                            } label: {
                                Image(systemName: "xmark").font(.system(size: 8, weight: .bold))
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(Palette.card, in: Capsule())
                        .overlay(Capsule().stroke(Palette.line, lineWidth: 0.8))
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField("Add a person", text: $newPerson)
                        .focused($isInputFocused)
                        .font(.system(size: 13, design: .rounded))
                        .submitLabel(.done)
                        .onSubmit {
                            addSplitPerson(named: nil)
                            isInputFocused = false
                        }
                    
                    Button{
                        addSplitPerson(named: nil)
                    } label: {
                        Label("Add person", systemImage: "person.badge.plus")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 13).padding(.vertical, 10)
                            .background(Palette.accent, in: Capsule())
                    }
                    .buttonStyle(PremiumButtonStyle())
                    .disabled(newPerson.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                let matches = store.favoritePeople.filter {
                    !people.contains($0) && (newPerson.isEmpty || $0.localizedCaseInsensitiveContains(newPerson))
                }
                if !matches.isEmpty && !newPerson.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    VStack(spacing: 0) {
                        ForEach(matches, id: \.self) { favourite in
                            Button {
                                addSplitPerson(named: favourite)
                            } label: {
                                HStack(spacing: 9) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(Palette.accent)
                                    Text(favourite)
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(Palette.ink)
                                    Spacer()
                                    Text("FAVOURITE")
                                        .font(.system(size: 8, weight: .bold, design: .rounded))
                                        .tracking(0.8)
                                        .foregroundStyle(Palette.secondary)
                                }
                                .padding(.horizontal, 12).padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if favourite != matches.last {
                                Rule()
                            }
                        }
                    }
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.line, lineWidth: 0.8))
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) { Rule() }
            if !store.favoritePeople.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    Eyebrow(text: "Your people")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            ForEach(store.favoritePeople, id: \.self) { favorite in
                                if !people.contains(favorite) {
                                    Button {
                                        if people.count < 12 { people.append(favorite); store.tap() }
                                    } label: {
                                        Label(favorite, systemImage: "plus")
                                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                                            .foregroundStyle(Palette.accent)
                                            .padding(.horizontal, 10).padding(.vertical, 7)
                                            .background(Palette.card, in: Capsule())
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func addSplitPerson(named suggestedName: String? = nil) {
        let name = (suggestedName ?? newPerson).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty,
              people.count < 12,
              !people.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { return }
        withAnimation(.snappy(duration: 0.22)) {
            people.append(name)
            newPerson = ""
        }
        store.tap()
    }

    private var addItemSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Add to the table")
            TextField("What did you order?", text: $itemTitle)
                .focused($isInputFocused)
                .font(.system(size: 14, design: .rounded))
                .submitLabel(.done)
                .onSubmit { isInputFocused = false }
                .padding(13).background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Text(currencySymbol)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Palette.secondary)
                    TextField("Unit price", text: $itemPrice)
                        .focused($isInputFocused)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 14, design: .rounded))
                }
                .padding(13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                HStack(spacing: 9) {
                    Button {
                        itemQuantity = max(1, itemQuantity - 1)
                        store.tap()
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 30, height: 42)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Decrease quantity")
                    .disabled(itemQuantity <= 1)
                    Text("\(itemQuantity)")
                        .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
                        .frame(minWidth: 16)
                        .accessibilityLabel("Quantity \(itemQuantity)")
                    Button {
                        itemQuantity = min(99, itemQuantity + 1)
                        store.tap()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 30, height: 42)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Increase quantity")
                    .disabled(itemQuantity >= 99)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 7)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.line.opacity(0.8), lineWidth: 0.8))
                Button {
                    let price = Decimal.fromUserInput(itemPrice) ?? 0
                    let name = itemTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    if price > 0 && !name.isEmpty && !people.isEmpty {
                        items.append(PremiumItem(name: name, unitPrice: price.roundedMoney, quantity: min(99, max(1, itemQuantity)), people: Set(people)))
                        itemTitle = ""; itemPrice = ""; itemQuantity = 1
                        store.tap()
                    }
                } label: {
                    Text("Add item").font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white).padding(.horizontal, 16).padding(.vertical, 14)
                        .background(Palette.accent, in: Capsule())
                }
            }
        }
    }

    private var itemsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(text: "The order · \(items.count) items")
            if items.isEmpty {
                Text("Your shared table starts here.")
                    .font(.system(size: 13, design: .serif)).italic().foregroundStyle(Palette.secondary)
                    .padding(.vertical, 12)
            }
            ForEach($items) { $item in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.name).font(.system(size: 14, weight: .semibold, design: .rounded))
                            Text("\(item.quantity) × \(money(item.unitPrice, store.currency)) · \(money(item.amount, store.currency))").font(.system(size: 11, design: .rounded)).foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) { items.removeAll { $0.id == item.id } } label: {
                            Image(systemName: "trash").font(.system(size: 12))
                        }
                    }
                    HStack(spacing: 12) {
                        Text("Quantity").font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(Palette.secondary)
                        Button { item.quantity = max(1, item.quantity - 1) } label: { Image(systemName: "minus.circle") }
                        Text("\(item.quantity)").font(.system(size: 12, weight: .bold, design: .rounded).monospacedDigit())
                        Button { item.quantity = min(99, item.quantity + 1) } label: { Image(systemName: "plus.circle") }
                        Spacer()
                        Text(money(item.amount, store.currency)).font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .buttonStyle(.plain)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(people, id: \.self) { name in
                                let selected = item.people.contains(name)
                                Button {
                                    if selected {
                                        if item.people.count > 1 {
                                            item.people.remove(name)
                                        }
                                    } else {
                                        item.people.insert(name)
                                    }
                                    store.tap()
                                } label: {
                                    Text(name).font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundStyle(selected ? .white : Palette.secondary)
                                        .padding(.horizontal, 10).padding(.vertical, 7)
                                        .background(selected ? Palette.deep : Palette.paper, in: Capsule())
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 11)
                .overlay(alignment: .bottom) { Rule() }
            }
        }
    }

    private var breakdown: some View {
        VStack(alignment: .leading, spacing: 13) {
            Eyebrow(text: "Settle up")
            HStack {
                Text("Tip").font(.system(size: 13, weight: .medium, design: .rounded))
                Spacer()
                Text(money(tipAmount, store.currency))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.accent)
            }
            Picker("Tip type", selection: $tipMode) {
                Text("Percentage").tag("percentage")
                Text("Fixed amount").tag("fixed")
            }
            .pickerStyle(.segmented)
            .tint(Palette.accent)
            if tipMode == "percentage" {
                HStack(spacing: 7) {
                    ForEach([0, 10, 15, 18, 20, 25], id: \.self) { value in
                        Button {
                            tip = value
                            store.tap()
                        } label: {
                            Text("\(value)%")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(tip == value ? Palette.card : Palette.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(tip == value ? Palette.deep : Palette.paper, in: Capsule())
                        }
                    }
                }
            } else {
                HStack(spacing: 8) {
                    Text(currencySymbol).foregroundStyle(Palette.secondary)
                    TextField("Tip amount", text: $fixedTip)
                        .focused($isInputFocused)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                    Spacer()
                }
                .padding(12)
                .background(Palette.paper, in: RoundedRectangle(cornerRadius: 11))
            }
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Eyebrow(text: "Tax (%)")
                    TextField("Enter tax %", text: $tax)
                        .focused($isInputFocused)
                        .keyboardType(.decimalPad)
                        .padding(11)
                        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 10))
                }
                VStack(alignment: .leading, spacing: 5) {
                    Eyebrow(text: "Discount (\(currencySymbol))")
                    TextField("Enter discount", text: $discount)
                        .focused($isInputFocused)
                        .keyboardType(.decimalPad)
                        .padding(11)
                        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            ForEach(people, id: \.self) { person in
                HStack {
                    Text(person).font(.system(size: 13, weight: .medium, design: .rounded))
                    Spacer()
                    Text(money(personAmount(person), store.currency))
                        .font(.system(size: 14, weight: .semibold, design: .rounded).monospacedDigit())
                }
            }
            Rule()
            HStack {
                Text("Total").font(.system(size: 14, weight: .bold, design: .rounded))
                Spacer()
                Text(money(grandTotal, store.currency)).font(.system(size: 15, weight: .bold, design: .rounded))
            }
            Button {
                let record = TipEntry(
                    subtotal: subtotal, tip: tipAmount, total: grandTotal,
                    people: people.count, currency: store.currency, percentage: tip,
                    taxAmount: taxAmount, discountAmount: discountAmount,
                    tipMode: tipMode, kind: "Itemized split",
                    splitDetails: people.map { SavedSplitPerson(name: $0, amount: personAmount($0)) },
                    items: items.map { SavedSplitItem(id: $0.id, name: $0.name, unitPrice: $0.unitPrice, quantity: $0.quantity, assignedPeople: Array($0.people).sorted()) }
                )
                store.save(record)
                resetSplit()
                store.tap()
                showSaved = true
            } label: {
                Label("Save split to Activity", systemImage: "bookmark")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Palette.accent).frame(maxWidth: .infinity).padding(12)
                    .background(Palette.paper, in: Capsule())
            }
            .disabled(items.isEmpty)
            .alert("Split saved", isPresented: $showSaved) {
                Button("Done", role: .cancel) {}
            } message: { Text("The complete split is now in Activity.") }
            ShareLink(item: shareText) {
                Label("Share the split", systemImage: "arrow.up.right")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white).frame(maxWidth: .infinity).padding(14)
                    .background(Palette.deep, in: Capsule())
            }
        }
        .padding(17)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func resetSplit() {
        people = store.defaultSplitPeople
        newPerson = ""
        itemTitle = ""
        itemPrice = ""
        itemQuantity = 1
        items = []
        tip = store.defaultTip
        tipMode = "percentage"
        fixedTip = ""
        tax = ""
        discount = ""
    }

    private func personAmount(_ name: String) -> Decimal {
        splitResult.personAmounts[name] ?? 0
    }
    private var shareText: String {
        (["MR. TIP — LET'S SETTLE UP", "", "Order total: \(money(grandTotal, store.currency))", "Items:"] +
         items.map { "• \($0.name) — \($0.quantity) × \(money($0.unitPrice, store.currency)) = \(money($0.amount, store.currency))" } +
         ["", "Each person's share:"] + people.map { "\($0): \(money(personAmount($0), store.currency))" } +
         ["", "Includes tax, discount and \(tipMode == "fixed" ? money(tipAmount, store.currency) + " fixed tip" : "\(tip)% tip").", "Made with Mr. Tip"]).joined(separator: "\n")
    }
}


struct SplitCalculationResult {
    let subtotal: Decimal
    let discount: Decimal
    let taxableBase: Decimal
    let tax: Decimal
    let tip: Decimal
    let total: Decimal
    let personAmounts: [String: Decimal]
}

enum SplitMath {
    static func calculate(
        items: [PremiumItem],
        people: [String],
        discount: Decimal,
        taxPercent: Decimal,
        tipPercent: Int,
        fixedTip: Decimal,
        usesFixedTip: Bool
    ) -> SplitCalculationResult {
        var names: [String] = []
        for rawName in people {
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty,
                  !names.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { continue }
            names.append(name)
        }
        let subtotal = items.reduce(Decimal.zero) { $0 + max(0, $1.amount) }.roundedMoney
        let safeDiscount = min(subtotal, max(0, discount)).roundedMoney
        let taxableBase = max(0, subtotal - safeDiscount)
        let tax = (taxableBase * max(0, taxPercent) / 100).roundedMoney
        let tip: Decimal
        if usesFixedTip {
            tip = max(0, fixedTip).roundedMoney
        } else {
            tip = ((taxableBase + tax) * Decimal(max(0, tipPercent)) / 100).roundedMoney
        }
        let total = (taxableBase + tax + tip).roundedMoney

        guard !names.isEmpty else {
            return SplitCalculationResult(
                subtotal: subtotal, discount: safeDiscount, taxableBase: taxableBase,
                tax: tax, tip: tip, total: total, personAmounts: [:]
            )
        }

        var baseShares = Dictionary(uniqueKeysWithValues: names.map { ($0, Decimal.zero) })
        for item in items {
            let assigned = names.filter { item.people.contains($0) }
            let recipients = assigned.isEmpty ? names : assigned
            let share = max(0, item.amount) / Decimal(recipients.count)
            for person in recipients {
                baseShares[person, default: 0] += share
            }
        }

        let baseTotal = baseShares.values.reduce(Decimal.zero, +)
        var rawAmounts: [String: Decimal] = [:]
        for person in names {
            let originalShare = baseShares[person, default: 0]
            let adjustedShare = subtotal > 0 ? originalShare * taxableBase / subtotal : 0
            let taxShare = taxableBase > 0 ? tax * adjustedShare / taxableBase : 0
            let tipShare: Decimal
            if usesFixedTip {
                let weight = baseTotal > 0
                    ? originalShare / baseTotal
                    : Decimal(1) / Decimal(names.count)
                tipShare = tip * weight
            } else {
                tipShare = (adjustedShare + taxShare) * Decimal(max(0, tipPercent)) / 100
            }
            rawAmounts[person] = adjustedShare + taxShare + tipShare
        }

        // Round each person's amount and put any rounding remainder on the
        // final participant so the displayed shares always reconcile to total.
        var amounts: [String: Decimal] = [:]
        var allocated = Decimal.zero
        for (index, person) in names.enumerated() {
            if index == names.count - 1 {
                amounts[person] = (total - allocated).roundedMoney
            } else {
                let value = (rawAmounts[person] ?? 0).roundedMoney
                amounts[person] = value
                allocated += value
            }
        }

        return SplitCalculationResult(
            subtotal: subtotal, discount: safeDiscount, taxableBase: taxableBase,
            tax: tax, tip: tip, total: total, personAmounts: amounts
        )
    }
}
