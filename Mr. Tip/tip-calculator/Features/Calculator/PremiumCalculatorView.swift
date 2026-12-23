import SwiftUI

struct PremiumCalculatorView: View {
    @ObservedObject var store: TipStore
    @State private var bill = ""
    @State private var tip = 18
    @State private var tipMode = "percentage"
    @State private var fixedTip = ""
    @State private var people = 2
    @State private var tax = ""
    @State private var discount = ""
    @State private var showExtras = false
    @State private var showSaved = false
    @State private var showCurrency = false
    @FocusState private var billFocused: Bool

    private var amount: Decimal { max(0, Decimal.fromUserInput(bill) ?? 0).roundedMoney }
    private var taxValue: Decimal { max(0, Decimal.fromUserInput(tax) ?? 0) }
    private var discountValue: Decimal { max(0, Decimal.fromUserInput(discount) ?? 0) }
    private var effectiveDiscount: Decimal { min(amount, discountValue).roundedMoney }
    private var result: (tax: Decimal, tip: Decimal, total: Decimal, each: Decimal) {
        let calculated = TipMath.calculate(amount, tipPercent: tip, people: people, taxPercent: taxValue, discount: discountValue)
        if tipMode == "fixed" {
            let base = max(0, amount - min(amount, discountValue))
            let fixedAmount = max(0, Decimal.fromUserInput(fixedTip) ?? 0).roundedMoney
            let total = (base + calculated.tax + fixedAmount).roundedMoney
            return (calculated.tax, fixedAmount, total, (total / Decimal(max(1, people))).roundedMoney)
        }
        return calculated
    }
    private var hasAmount: Bool { amount > 0 }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                    .onTapGesture { billFocused = false }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 25) {
                        masthead
                        billInput
                        tipPicker
                        splitControl
                        totalPanel
                        footerActions
                    }
                    .padding(.horizontal, 23)
                    .padding(.top, 15)
                    .padding(.bottom, 32)
                    .frame(maxWidth: 680)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { billFocused = false }
                }
            }
            .alert("Saved", isPresented: $showSaved) {
                Button("Done", role: .cancel) {}
            } message: { Text("Your bill is in Activity.") }
            .sheet(isPresented: $showCurrency) {
                CurrencyPicker(currency: $store.currency)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var masthead: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Text("mr. tip").font(.system(size: 32, weight: .bold, design: .serif)).tracking(-1.6)
                    Circle().fill(Palette.accent).frame(width: 7, height: 7).offset(y: -7)
                }
                Text("GOOD FOOD. GOOD COMPANY. ANY TIME.")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(1.35).foregroundStyle(Palette.secondary)
            }
            Spacer()
            Button { showCurrency = true } label: {
                HStack(spacing: 5) {
                    Text(store.currency)
                    Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(Palette.card, in: Capsule())
                .overlay(Capsule().stroke(Palette.line, lineWidth: 0.8))
            }
            .buttonStyle(PremiumButtonStyle())
            .accessibilityLabel("Choose currency")
        }
    }

    private var billInput: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 8) {
                Eyebrow(text: "The bill")
                Spacer(minLength: 8)
                Button {
                    resetCalculator()
                    store.tap()
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Palette.accent)
                }
                .buttonStyle(PremiumButtonStyle())
                .disabled(bill.isEmpty && tax.isEmpty && discount.isEmpty && fixedTip.isEmpty)
                .opacity(bill.isEmpty && tax.isEmpty && discount.isEmpty && fixedTip.isEmpty ? 0.4 : 1)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(currencySymbol)
                    .font(.system(size: 22, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.secondary)
                TextField("0.00", text: $bill)
                    .font(.system(size: 54, weight: .medium, design: .rounded))
                    .tracking(-2.2)
                    .foregroundStyle(Palette.ink)
                    .keyboardType(.decimalPad)
                    .focused($billFocused)
                    .minimumScaleFactor(0.55)
                    .accessibilityLabel("Bill amount")
            }
            Rule()
            HStack {
                Text("BEFORE TIP")
                Spacer()
                Button {
                    withAnimation(.snappy(duration: 0.25)) { showExtras.toggle() }
                    store.tap()
                } label: {
                    HStack(spacing: 5) {
                        Text(showExtras ? "Less detail" : "Add tax or discount")
                        Image(systemName: showExtras ? "minus" : "plus")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                }
                .buttonStyle(PremiumButtonStyle())
            }
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .tracking(1.15)
            .foregroundStyle(Palette.secondary)
            if showExtras {
                HStack(spacing: 12) {
                    miniField("TAX %", text: $tax)
                    miniField("DISCOUNT", text: $discount)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.top, 8)
    }

    private func miniField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Eyebrow(text: title)
            TextField("0", text: text)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .keyboardType(.decimalPad)
                .focused($billFocused)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) { Rule() }
        }
        .frame(maxWidth: .infinity)
    }

    private var tipPicker: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                Eyebrow(text: "Leave a little extra")
                Spacer()
                Text(money(result.tip, store.currency))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .contentTransition(.numericText())
            }
            Picker("Tip type", selection: $tipMode) {
                Text("Percentage").tag("percentage")
                Text("Fixed amount").tag("fixed")
            }
            .pickerStyle(.segmented)
            .tint(Palette.accent)
            if tipMode == "fixed" {
                HStack(spacing: 8) {
                    Text(currencySymbol).foregroundStyle(Palette.secondary)
                    TextField("20.00", text: $fixedTip)
                        .keyboardType(.decimalPad)
                        .focused($billFocused)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                    Spacer()
                    Text("Tip amount").font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(Palette.secondary)
                }
                .padding(12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                .transition(.move(edge: .top).combined(with: .opacity))
            } else {
            HStack(spacing: 8) {
                ForEach([10, 15, 18, 20, 25], id: \.self) { value in
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { tip = value }
                        store.tap()
                    } label: {
                        VStack(spacing: 4) {
                            Text("\(value)%")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                            if value == 18 { Text("NICE").font(.system(size: 7, weight: .heavy)).tracking(0.8) }
                            else { Text(" ").font(.system(size: 7)) }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(tip == value ? Palette.card : Palette.ink)
                        .background(tip == value ? Palette.deep : Palette.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(tip == value ? Palette.deep : Palette.line.opacity(0.8), lineWidth: 0.8))
                    }
                    .buttonStyle(PremiumButtonStyle())
                    .accessibilityAddTraits(tip == value ? .isSelected : [])
                }
            }
            HStack(spacing: 8) {
                Text("CUSTOM")
                    .font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.1)
                    .foregroundStyle(Palette.secondary)
                Spacer()
                Button { tip = max(0, tip - 1); store.tap() } label: {
                    Image(systemName: "minus").frame(width: 29, height: 29)
                }
                .accessibilityLabel("Decrease tip")
                Text("\(tip)%")
                    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                    .frame(minWidth: 38)
                Button { tip = min(100, tip + 1); store.tap() } label: {
                    Image(systemName: "plus").frame(width: 29, height: 29)
                }
                .accessibilityLabel("Increase tip")
            }
            .foregroundStyle(Palette.ink)
            .buttonStyle(.plain)
            }
        }
    }

    private var splitControl: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow(text: "Around the table")
                Text("Split between").font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(Palette.ink)
            }
            Spacer()
            HStack(spacing: 15) {
                circleControl("minus") { people = max(1, people - 1) }
                Text("\(people)")
                    .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                    .frame(minWidth: 16)
                    .contentTransition(.numericText())
                circleControl("plus") { people = min(30, people + 1) }
            }
        }
        .padding(.vertical, 3)
    }

    private func circleControl(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) { action() }
            store.tap()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Palette.ink)
                .frame(width: 32, height: 32)
                .background(Palette.card, in: Circle())
                .overlay(Circle().stroke(Palette.line, lineWidth: 0.8))
        }
        .buttonStyle(PremiumButtonStyle())
    }

    private var totalPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Eyebrow(text: "Your share")
                    .foregroundStyle(Palette.lime.opacity(0.85))
                Spacer()
                Image(systemName: "sparkle")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.lime)
            }
            .padding(.bottom, 14)
            Text(hasAmount ? money(result.each, store.currency) : money(0, store.currency))
                .font(.system(size: 37, weight: .semibold, design: .serif))
                .tracking(-1.2)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .contentTransition(.numericText())
                .padding(.bottom, 3)
            Text("per person · \(people) at the table")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.62))
            Rectangle().fill(.white.opacity(0.15)).frame(height: 1).padding(.vertical, 17)
            HStack(spacing: 0) {
                totalDetail("TIP", money(result.tip, store.currency))
                Spacer()
                totalDetail("TAX", money(result.tax, store.currency))
                Spacer()
                totalDetail("TOTAL", money(result.total, store.currency))
            }
        }
        .padding(20)
        .background(Palette.deep, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Circle().stroke(.white.opacity(0.06), lineWidth: 1).frame(width: 130).offset(x: 40, y: -55).clipped()
        }
    }

    private func totalDetail(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1.2).foregroundStyle(Palette.lime.opacity(0.8))
            Text(value).font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    private var footerActions: some View {
        HStack(spacing: 12) {
            Button {
                guard hasAmount else { return }
                store.save(TipEntry(subtotal: amount, tip: result.tip, total: result.total, people: people, currency: store.currency, percentage: tip, taxAmount: result.tax, discountAmount: effectiveDiscount, tipMode: tipMode))
                resetCalculator()
                store.tap()
                showSaved = true
            } label: {
                Label("Save this bill", systemImage: "bookmark")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Palette.card, in: Capsule())
                    .overlay(Capsule().stroke(Palette.line, lineWidth: 0.8))
            }
            .disabled(!hasAmount).opacity(hasAmount ? 1 : 0.5)
            ShareLink(item: "mr. tip\nTotal \(money(result.total, store.currency))\nTip \(money(result.tip, store.currency))\n\(people) people · \(money(result.each, store.currency)) each") {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.card)
                    .frame(width: 46, height: 46)
                    .background(Palette.accent, in: Circle())
            }
            .accessibilityLabel("Share bill")
            Button {
                bill = ""; tax = ""; discount = ""; tip = store.defaultTip; tipMode = "percentage"; fixedTip = ""; people = 2
                store.tap()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.secondary)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Clear bill")
        }
        .buttonStyle(PremiumButtonStyle())
    }

    private func resetCalculator() {
        bill = ""
        tax = ""
        discount = ""
        fixedTip = ""
        tip = store.defaultTip
        tipMode = "percentage"
        people = 2
        showExtras = false
        billFocused = false
    }

    private var currencySymbol: String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = store.currency
        return f.currencySymbol ?? store.currency
    }
}

// MARK: - Split workspace
