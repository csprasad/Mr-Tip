import SwiftUI
import UIKit

// MARK: - Money and calculation

struct TipEntry: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    var subtotal: Decimal
    var tip: Decimal
    var total: Decimal
    var people: Int
    var currency: String
    var percentage: Int
}

enum TipMath {
    static func calculate(_ subtotal: Decimal, tipPercent: Int, people: Int, taxPercent: Decimal = 0, discount: Decimal = 0) -> (tax: Decimal, tip: Decimal, total: Decimal, each: Decimal) {
        let base = max(0, subtotal - min(subtotal, max(0, discount)))
        let tax = base * max(0, taxPercent) / 100
        let tip = (base + tax) * Decimal(max(0, tipPercent)) / 100
        let total = base + tax + tip
        return (tax, tip, total, (total / Decimal(max(1, people))).roundedMoney)
    }
}

extension Decimal {
    var roundedMoney: Decimal {
        var input = self
        var output = Decimal()
        NSDecimalRound(&output, &input, 2, .bankers)
        return output
    }
}

func money(_ value: Decimal, _ currency: String) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = currency
    f.maximumFractionDigits = 2
    f.minimumFractionDigits = 2
    return f.string(from: NSDecimalNumber(decimal: value)) ?? "\(currency) \(value)"
}

// MARK: - Store

@MainActor
final class TipStore: ObservableObject {
    @Published var history: [TipEntry] = []
    @Published var currency = Locale.current.currency?.identifier ?? "USD"
    @Published var defaultTip = 18
    @Published var haptics = true

    private let key = "mrtip.premium.history"
    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([TipEntry].self, from: data) { history = decoded }
        currency = UserDefaults.standard.string(forKey: "mrtip.premium.currency") ?? currency
        defaultTip = UserDefaults.standard.object(forKey: "mrtip.premium.tip") as? Int ?? 18
        haptics = UserDefaults.standard.object(forKey: "mrtip.premium.haptics") as? Bool ?? true
    }
    func save(_ entry: TipEntry) {
        history.insert(entry, at: 0)
        history = Array(history.prefix(80))
        if let data = try? JSONEncoder().encode(history) { UserDefaults.standard.set(data, forKey: key) }
    }
    func delete(_ entry: TipEntry) {
        history.removeAll { $0.id == entry.id }
        if let data = try? JSONEncoder().encode(history) { UserDefaults.standard.set(data, forKey: key) }
    }
    func persist() {
        UserDefaults.standard.set(currency, forKey: "mrtip.premium.currency")
        UserDefaults.standard.set(defaultTip, forKey: "mrtip.premium.tip")
        UserDefaults.standard.set(haptics, forKey: "mrtip.premium.haptics")
    }
    func tap() {
        if haptics { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    }
}

// MARK: - Visual language

private enum Palette {
    static let paper = Color(red: 0.965, green: 0.953, blue: 0.925)
    static let card = Color(red: 0.995, green: 0.989, blue: 0.972)
    static let ink = Color(red: 0.14, green: 0.16, blue: 0.15)
    static let secondary = Color(red: 0.47, green: 0.48, blue: 0.44)
    static let line = Color(red: 0.87, green: 0.86, blue: 0.82)
    static let accent = Color(red: 0.83, green: 0.34, blue: 0.20)
    static let deep = Color(red: 0.15, green: 0.22, blue: 0.19)
    static let lime = Color(red: 0.83, green: 0.89, blue: 0.62)
}

struct Eyebrow: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .tracking(1.7)
            .foregroundStyle(Palette.secondary)
    }
}

struct Rule: View {
    var body: some View { Rectangle().fill(Palette.line).frame(height: 1) }
}

struct PremiumButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - App shell

struct MrTipRootView: View {
    @StateObject private var store = TipStore()
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            PremiumCalculatorView(store: store)
                .tabItem { Label("Tip", systemImage: "plus.forwardslash.minus") }.tag(0)
            PremiumSplitView(store: store)
                .tabItem { Label("Split", systemImage: "person.2") }.tag(1)
            PremiumHistoryView(store: store)
                .tabItem { Label("Activity", systemImage: "clock") }.tag(2)
            PremiumSettingsView(store: store)
                .tabItem { Label("More", systemImage: "ellipsis") }.tag(3)
        }
        .tint(Palette.accent)
        .preferredColorScheme(.light)
    }
}

// MARK: - Main calculator

struct PremiumCalculatorView: View {
    @ObservedObject var store: TipStore
    @State private var bill = ""
    @State private var tip = 18
    @State private var people = 2
    @State private var tax = ""
    @State private var discount = ""
    @State private var showExtras = false
    @State private var showSaved = false
    @State private var showCurrency = false
    @FocusState private var billFocused: Bool

    private var amount: Decimal { Decimal(string: bill.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var taxValue: Decimal { Decimal(string: tax) ?? 0 }
    private var discountValue: Decimal { Decimal(string: discount) ?? 0 }
    private var result: (tax: Decimal, tip: Decimal, total: Decimal, each: Decimal) {
        TipMath.calculate(amount, tipPercent: tip, people: people, taxPercent: taxValue, discount: discountValue)
    }
    private var hasAmount: Bool { amount > 0 }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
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
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .toolbar(.hidden, for: .navigationBar)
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
                Text("GOOD EVENING. GREAT COMPANY.")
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
            Eyebrow(text: "The bill")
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
                store.save(TipEntry(subtotal: amount, tip: result.tip, total: result.total, people: people, currency: store.currency, percentage: tip))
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
                bill = ""; tax = ""; discount = ""; tip = store.defaultTip; people = 2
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

    private var currencySymbol: String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = store.currency
        return f.currencySymbol ?? store.currency
    }
}

// MARK: - Split workspace

struct PremiumSplitView: View {
    @ObservedObject var store: TipStore
    @State private var people = ["You", "Friend"]
    @State private var newPerson = ""
    @State private var itemTitle = ""
    @State private var itemPrice = ""
    @State private var items: [PremiumItem] = []
    @State private var tip = 18

    private var subtotal: Decimal { items.reduce(0) { $0 + $1.amount } }
    private var tipAmount: Decimal { subtotal * Decimal(tip) / 100 }

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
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
                }
            }
            .navigationTitle("Split")
            .navigationBarTitleDisplayMode(.inline)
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
                            Button { if people.count > 1 { people.removeAll { $0 == name } } } label: {
                                Image(systemName: "xmark").font(.system(size: 8, weight: .bold))
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(Palette.card, in: Capsule())
                        .overlay(Capsule().stroke(Palette.line, lineWidth: 0.8))
                    }
                }
            }
            HStack {
                TextField("Add a person", text: $newPerson).font(.system(size: 13, design: .rounded))
                Button {
                    let name = newPerson.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !name.isEmpty && people.count < 12 { people.append(name); newPerson = "" }
                } label: { Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundStyle(Palette.accent) }
            }
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) { Rule() }
        }
    }

    private var addItemSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: "Add to the table")
            TextField("What did you order?", text: $itemTitle)
                .font(.system(size: 14, design: .rounded))
                .padding(13).background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
            HStack {
                TextField("Amount", text: $itemPrice).keyboardType(.decimalPad)
                    .font(.system(size: 14, design: .rounded))
                    .padding(13).background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
                Button {
                    let price = Decimal(string: itemPrice) ?? 0
                    if price > 0 && !itemTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                        items.append(PremiumItem(name: itemTitle, amount: price, people: Set(people)))
                        itemTitle = ""; itemPrice = ""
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
                            Text(money(item.amount, store.currency)).font(.system(size: 11, design: .rounded)).foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) { items.removeAll { $0.id == item.id } } label: {
                            Image(systemName: "trash").font(.system(size: 12))
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(people, id: \.self) { name in
                                let selected = item.people.contains(name)
                                Button {
                                    if selected { item.people.remove(name) } else { item.people.insert(name) }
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
                Picker("Tip", selection: $tip) {
                    ForEach([0, 10, 15, 18, 20, 25], id: \.self) { Text("\($0)%").tag($0) }
                }.pickerStyle(.menu).tint(Palette.accent)
            }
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
                Text(money(subtotal + tipAmount, store.currency)).font(.system(size: 15, weight: .bold, design: .rounded))
            }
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

    private func personAmount(_ name: String) -> Decimal {
        let base = items.reduce(Decimal.zero) { partial, item in
            guard item.people.contains(name), !item.people.isEmpty else { return partial }
            return partial + item.amount / Decimal(item.people.count)
        }
        let gratuity = subtotal > 0 ? tipAmount * base / subtotal : 0
        return (base + gratuity).roundedMoney
    }
    private var shareText: String {
        (["mr. tip · let's settle up", ""] + people.map { "\($0): \(money(personAmount($0), store.currency))" }).joined(separator: "\n")
    }
}

struct PremiumItem: Identifiable {
    let id = UUID()
    var name: String
    var amount: Decimal
    var people: Set<String>
}

// MARK: - Activity and preferences

struct PremiumHistoryView: View {
    @ObservedObject var store: TipStore
    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                if store.history.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "receipt").font(.system(size: 30, weight: .light)).foregroundStyle(Palette.accent)
                        Text("Nothing on the tab.").font(.system(size: 25, weight: .medium, design: .serif))
                        Text("Saved calculations will find a home here.")
                            .font(.system(size: 12, design: .rounded)).foregroundStyle(Palette.secondary)
                    }
                    .multilineTextAlignment(.center).padding(30)
                } else {
                    List {
                        ForEach(store.history) { entry in
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Text(money(entry.total, entry.currency)).font(.system(size: 19, weight: .semibold, design: .serif))
                                    Spacer()
                                    Text(entry.date, format: .dateTime.month(.abbreviated).day())
                                        .font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(Palette.secondary)
                                }
                                HStack {
                                    Text("\(entry.percentage)% tip · \(entry.people) people")
                                    Spacer()
                                    Text(money(entry.total / Decimal(max(1, entry.people)), entry.currency) + " each")
                                }
                                .font(.system(size: 10, design: .rounded)).foregroundStyle(Palette.secondary)
                            }
                            .padding(.vertical, 7)
                            .listRowBackground(Palette.card)
                            .swipeActions { Button(role: .destructive) { store.delete(entry) } label: { Label("Delete", systemImage: "trash") } }
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Activity")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct PremiumSettingsView: View {
    @ObservedObject var store: TipStore
    var body: some View {
        NavigationStack {
            ZStack {
                Palette.paper.ignoresSafeArea()
                Form {
                    Section("Your defaults") {
                        Picker("Usual tip", selection: $store.defaultTip) {
                            ForEach([10, 15, 18, 20, 25], id: \.self) { Text("\($0)%").tag($0) }
                        }
                        Picker("Currency", selection: $store.currency) {
                            ForEach(["USD", "EUR", "GBP", "INR", "CAD", "AUD", "JPY", "SGD", "AED", "CHF"], id: \.self) { Text($0).tag($0) }
                        }
                    }
                    Section("Little details") {
                        Toggle("Haptic feedback", isOn: $store.haptics)
                    }
                    Section {
                        LabeledContent("Mr. Tip", value: "Version 2.1")
                        Text("Made for good meals and good company.")
                            .font(.system(size: 12, design: .serif)).italic().foregroundStyle(Palette.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: store.defaultTip) { _, _ in store.persist() }
            .onChange(of: store.currency) { _, _ in store.persist() }
            .onChange(of: store.haptics) { _, _ in store.persist() }
        }
    }
}

struct CurrencyPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var currency: String
    private let options = ["USD", "EUR", "GBP", "INR", "CAD", "AUD", "JPY", "SGD", "AED", "CHF", "NZD", "SEK"]
    var body: some View {
        NavigationStack {
            List(options, id: \.self) { code in
                Button {
                    currency = code
                    dismiss()
                } label: {
                    HStack {
                        Text(code).font(.system(.body, design: .rounded).weight(.semibold))
                        Spacer()
                        Text(Locale.current.localizedString(forCurrencyCode: code) ?? code)
                            .foregroundStyle(.secondary)
                        if currency == code { Image(systemName: "checkmark").foregroundStyle(Palette.accent) }
                    }
                }
                .foregroundStyle(Palette.ink)
            }
            .navigationTitle("Currency")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }
}
