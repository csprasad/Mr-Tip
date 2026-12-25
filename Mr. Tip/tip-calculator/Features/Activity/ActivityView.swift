import SwiftUI

// MARK: - Activity and preferences

struct ActivityView: View {
    @ObservedObject var store: TipStore
    @State private var billPendingDeletion: TipEntry?
    @State private var isDeleteConfirmationPresented = false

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
                        Section {
                            ForEach(store.history) { entry in
                            DisclosureGroup {
                                VStack(alignment: .leading, spacing: 8) {
                                    detailLine("Subtotal", money(entry.subtotal, entry.currency))
                                    detailLine("Tax", money(entry.taxAmount ?? 0, entry.currency))
                                    detailLine("Discount", "−" + money(entry.discountAmount ?? 0, entry.currency))
                                    detailLine("Tip", money(entry.tip, entry.currency))
                                    Rule()
                                    detailLine("Total", money(entry.total, entry.currency))
                                    detailLine("Per person", money(entry.total / Decimal(max(1, entry.people)), entry.currency))
                                    if let savedItems = entry.items, !savedItems.isEmpty {
                                        Eyebrow(text: "Items")
                                        ForEach(savedItems) { item in
                                            detailLine("\(item.name) · \(item.quantity) × \(money(item.unitPrice, entry.currency))", money(item.unitPrice * Decimal(item.quantity), entry.currency))
                                            Text("Shared by: \(item.assignedPeople.joined(separator: ", "))").font(.system(size: 10, design: .rounded)).foregroundStyle(Palette.secondary)
                                        }
                                    }
                                    if let shares = entry.splitDetails {
                                        Eyebrow(text: "People · settlement")
                                        ForEach(shares) { person in detailLine(person.name, money(person.amount, entry.currency)) }
                                    }
                                    HStack(spacing: 22) {
                                        ShareLink(item: activityShareText(for: entry)) {
                                            Label("Share this bill", systemImage: "square.and.arrow.up")
                                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                .foregroundStyle(Palette.accent)
                                        }

                                        Button(role: .destructive) {
                                            billPendingDeletion = entry
                                            isDeleteConfirmationPresented = true
                                        } label: {
                                            Label("Delete bill", systemImage: "trash")
                                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                                .foregroundStyle(.red)
                                        }
                                    }
                                    .padding(.top, 8)
                                }.padding(.top, 8)
                            } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                HStack {
                                    Text(money(entry.total, entry.currency)).font(.system(size: 19, weight: .semibold, design: .serif))
                                    Spacer()
                                    Text(entry.date, format: .dateTime.month(.abbreviated).day())
                                        .font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(Palette.secondary)
                                }
                                HStack {
                                    Text("\(entry.kind ?? "Quick bill") · \(entry.tipMode == "fixed" ? "Fixed tip" : "\(entry.percentage)% tip") · \(entry.people) people")
                                    Spacer()
                                    Text(money(entry.total / Decimal(max(1, entry.people)), entry.currency) + " each")
                                }
                                .font(.system(size: 10, design: .rounded)).foregroundStyle(Palette.secondary)
                            }
                            }
                            .padding(.vertical, 7)
                            .listRowBackground(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Palette.card)
                            )
                            .swipeActions {
                                Button(role: .destructive) {
                                    billPendingDeletion = entry
                                    isDeleteConfirmationPresented = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            }
                        } header: {
                            Eyebrow(text: "Past bills")
                                .foregroundStyle(Palette.secondary)
                        }
                    }
                    .listStyle(.plain)
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollContentBackground(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .alert("Delete this bill?", isPresented: $isDeleteConfirmationPresented, presenting: billPendingDeletion) { entry in
                Button("Delete permanently", role: .destructive) {
                    store.delete(entry)
                    billPendingDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    billPendingDeletion = nil
                }
            } message: { _ in
                Text("This bill will be permanently deleted from this device. It cannot be restored.")
            }
        }
    }

    private func activityShareText(for entry: TipEntry) -> String {
        var lines = [
            "MR. TIP - BILL SUMMARY",
            "",
            entry.kind ?? "Quick bill",
            "Subtotal: \(money(entry.subtotal, entry.currency))",
            "Tax: \(money(entry.taxAmount ?? 0, entry.currency))",
            "Discount: \(money(entry.discountAmount ?? 0, entry.currency))",
            "Tip: \(money(entry.tip, entry.currency))",
            "Total: \(money(entry.total, entry.currency))",
            "People: \(entry.people)",
            "Each: \(money(entry.total / Decimal(max(1, entry.people)), entry.currency))"
        ]
        if let items = entry.items, !items.isEmpty {
            lines.append("")
            lines.append("Items:")
            lines += items.map { "• \($0.name) - \($0.quantity) × \(money($0.unitPrice, entry.currency)) = \(money($0.unitPrice * Decimal($0.quantity), entry.currency))" }
        }
        if let shares = entry.splitDetails, !shares.isEmpty {
            lines.append("")
            lines.append("Settlement:")
            lines += shares.map { "\($0.name): \(money($0.amount, entry.currency))" }
        }
        lines.append("")
        lines.append("Made with Mr. Tip")
        return lines.joined(separator: "\n")
    }

    private func detailLine(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 11, design: .rounded)).foregroundStyle(Palette.secondary)
            Spacer()
            Text(value).font(.system(size: 11, weight: .semibold, design: .rounded)).foregroundStyle(Palette.ink)
        }
    }
}
